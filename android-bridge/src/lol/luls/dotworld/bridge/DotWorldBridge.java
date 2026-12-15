package lol.luls.dotworld.bridge;

import android.accessibilityservice.AccessibilityServiceInfo;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.ComponentName;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.util.AtomicFile;
import android.util.Base64;
import android.view.accessibility.AccessibilityManager;
import android.view.View;
import android.view.Window;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.view.WindowManager;
import java.security.MessageDigest;
import java.security.KeyStore;
import java.io.File;
import java.io.FileOutputStream;
import java.nio.charset.StandardCharsets;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;
import java.util.Locale;
import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONObject;

/** Native fullscreen and device-private connection storage; legacy handoff is optional. */
public final class DotWorldBridge extends GodotPlugin {
    // Published by OpenAI at https://chatgpt.com/.well-known/assetlinks.json.
    static final String PRODUCTION_SIGNER = "b24f4bfbb3cf293f938703b9d87027c1102cc36dc4fa206910e08927db40473c";

    public DotWorldBridge(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "DotWorldBridge"; }

    private static final String CONNECTION_ALIAS = "dotworld.private.connection.v1";
    private String connectionStorageStatus = "not_attempted";
    @UsedByGodot public String connectionStorageStatus() { return connectionStorageStatus; }

    private AtomicFile connectionFile() {
        return new AtomicFile(new File(getActivity().getNoBackupFilesDir(), "dot-connection"));
    }

    private SecretKey connectionKey(boolean create) throws Exception {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore");
        store.load(null);
        if (store.containsAlias(CONNECTION_ALIAS)) return (SecretKey) store.getKey(CONNECTION_ALIAS, null);
        if (!create) return null;
        KeyGenerator generator = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore");
        generator.init(new KeyGenParameterSpec.Builder(CONNECTION_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT)
            .setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
        return generator.generateKey();
    }

    @UsedByGodot public boolean saveConnection(String identity, String runtimeKey) {
        if (!identity.matches("tunnel_(?:[a-z0-9]{4}_)?[a-z0-9]{32}") || runtimeKey.length() < 20 ||
            runtimeKey.length() > 512 || runtimeKey.contains("\n") || runtimeKey.contains("\r")) return false;
        AtomicFile file = connectionFile();
        FileOutputStream output = null;
        try {
            connectionStorageStatus = "encrypting";
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE, connectionKey(true));
            cipher.updateAAD((getActivity().getPackageName() + ":dot-connection:v1").getBytes(StandardCharsets.UTF_8));
            JSONObject payload = new JSONObject().put("tunnel_id", identity).put("key", runtimeKey);
            byte[] encrypted = cipher.doFinal(payload.toString().getBytes(StandardCharsets.UTF_8));
            JSONObject envelope = new JSONObject().put("v", 1)
                .put("iv", Base64.encodeToString(cipher.getIV(), Base64.NO_WRAP))
                .put("ciphertext", Base64.encodeToString(encrypted, Base64.NO_WRAP));
            output = file.startWrite();
            output.write(envelope.toString().getBytes(StandardCharsets.UTF_8));
            file.finishWrite(output);
            connectionStorageStatus = "saved";
            return true;
        } catch (Exception ignored) {
            connectionStorageStatus = "save_" + ignored.getClass().getSimpleName();
            if (output != null) file.failWrite(output);
            return false;
        }
    }

    @UsedByGodot public String loadConnection() {
        try {
            AtomicFile file = connectionFile();
            if (!file.getBaseFile().isFile() || file.getBaseFile().length() > 8192) return "{}";
            SecretKey key = connectionKey(false);
            if (key == null) return "{}";
            JSONObject envelope = new JSONObject(new String(file.readFully(), StandardCharsets.UTF_8));
            if (envelope.getInt("v") != 1) return "{}";
            byte[] iv = Base64.decode(envelope.getString("iv"), Base64.NO_WRAP);
            if (iv.length != 12) return "{}";
            Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.DECRYPT_MODE, key, new GCMParameterSpec(128, iv));
            cipher.updateAAD((getActivity().getPackageName() + ":dot-connection:v1").getBytes(StandardCharsets.UTF_8));
            byte[] payload = cipher.doFinal(Base64.decode(envelope.getString("ciphertext"), Base64.NO_WRAP));
            connectionStorageStatus = "loaded";
            return new JSONObject(new String(payload, StandardCharsets.UTF_8)).toString();
        } catch (Exception ignored) {
            connectionStorageStatus = "load_" + ignored.getClass().getSimpleName();
            return "{}";
        }
    }

    @UsedByGodot public boolean forgetConnection() {
        try {
            connectionFile().delete();
            KeyStore store = KeyStore.getInstance("AndroidKeyStore");
            store.load(null);
            if (store.containsAlias(CONNECTION_ALIAS)) store.deleteEntry(CONNECTION_ALIAS);
            return true;
        } catch (Exception ignored) { return false; }
    }

    @Override public void onMainResume() {
        super.onMainResume();
        fullscreen();
    }

    @UsedByGodot public void fullscreen() {
        Activity activity = getActivity();
        activity.runOnUiThread(() -> {
            Window window = activity.getWindow();
            if (Build.VERSION.SDK_INT >= 28) {
                WindowManager.LayoutParams params = window.getAttributes();
                params.layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
                window.setAttributes(params);
            }
            if (Build.VERSION.SDK_INT >= 30) {
                window.setDecorFitsSystemWindows(false);
                WindowInsetsController controller = window.getInsetsController();
                if (controller != null) {
                    controller.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
                    controller.hide(WindowInsets.Type.systemBars());
                }
            } else {
                window.getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY |
                    View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION |
                    View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN |
                    View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
            }
        });
    }

    static boolean trustedChatGPT(Activity activity) {
        return trustedPackage(activity);
    }

    static boolean trustedPackage(android.content.Context context) {
        try {
            PackageManager pm = context.getPackageManager();
            PackageInfo info = pm.getPackageInfo(BridgeState.CHATGPT,
                Build.VERSION.SDK_INT >= 28 ? PackageManager.GET_SIGNING_CERTIFICATES : PackageManager.GET_SIGNATURES);
            Signature[] signatures = Build.VERSION.SDK_INT >= 28
                ? info.signingInfo.getApkContentsSigners() : info.signatures;
            if (signatures == null || signatures.length != 1) return false;
            byte[] hash = MessageDigest.getInstance("SHA-256").digest(signatures[0].toByteArray());
            StringBuilder hex = new StringBuilder();
            for (byte b : hash) hex.append(String.format(Locale.ROOT, "%02x", b & 255));
            return PRODUCTION_SIGNER.equals(hex.toString());
        } catch (Exception ignored) { return false; }
    }

    private boolean enabled(Activity activity) {
        AccessibilityManager manager = (AccessibilityManager) activity.getSystemService(Activity.ACCESSIBILITY_SERVICE);
        String expected = new ComponentName(activity, DotAccessibilityService.class).flattenToString();
        for (AccessibilityServiceInfo info : manager.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)) {
            if (ComponentName.unflattenFromString(info.getId()) != null &&
                expected.equals(ComponentName.unflattenFromString(info.getId()).flattenToString())) return true;
        }
        return false;
    }

    @UsedByGodot public String status() {
        Activity activity = getActivity();
        JSONObject result = BridgeState.read(activity);
        BridgeState.active(activity, result); // Expire abandoned requests even when ChatGPT is closed.
        result = BridgeState.read(activity);
        try {
            result.remove("prompt");
            result.put("installed", trustedChatGPT(activity));
            result.put("enabled", enabled(activity));
            result.put("consent", BridgeState.prefs(activity).getBoolean("consent", false));
        } catch (Exception ignored) { }
        return result.toString();
    }

    @UsedByGodot public void setup() {
        final Activity activity = getActivity();
        activity.runOnUiThread(() -> new AlertDialog.Builder(activity)
            .setTitle("Connect your own ChatGPT Dot")
            .setMessage("Dot World can prepare a message in your signed-in ChatGPT app and read the reply containing this game's request ID. This uses Android Accessibility access only for ChatGPT, only while your message is pending. Password fields and other apps are excluded. Your game message and matching reply stay on this device. No Dot World server or account key is used.\n\nYou review the message and tap Send in ChatGPT. You can turn this access off in Android Settings. This experimental bridge still needs a real Dot round-trip verification.")
            .setNegativeButton("Cancel", null)
            .setPositiveButton("Continue to Android Settings", (dialog, which) -> {
                BridgeState.prefs(activity).edit().putBoolean("consent", true).commit();
                activity.startActivity(new Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS));
            }).show());
    }

    @UsedByGodot public boolean openDot() {
        final Activity activity = getActivity();
        if (!trustedChatGPT(activity)) return false;
        activity.runOnUiThread(() -> {
            try { activity.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://chatgpt.com/dots"))
                .setPackage(BridgeState.CHATGPT)); }
            catch (Exception ignored) {
                JSONObject state = BridgeState.read(activity);
                BridgeState.phase(activity, state.optString("id"), "blocked", "ChatGPT could not open its Dot screen. No send was attempted.");
            }
        });
        return true;
    }

    @UsedByGodot public boolean begin(String request, String prompt) {
        Activity activity = getActivity();
        if (!request.matches("[a-f0-9]{32}") || prompt.length() > 24000 || prompt.isEmpty() ||
            !trustedChatGPT(activity) || !enabled(activity) || !BridgeState.prefs(activity).getBoolean("consent", false)) return false;
        JSONObject previous = BridgeState.read(activity);
        if (!previous.optString("id").isEmpty()) return false; // Explicit cancellation/ack before another request.
        try {
            JSONObject state = new JSONObject();
            state.put("id", request).put("prompt", prompt).put("phase", "opening")
                .put("started", System.currentTimeMillis())
                .put("detail", "Opening your Dot in ChatGPT. Review the prepared message and tap Send there.");
            if (!BridgeState.write(activity, state)) return false;
            return openDot();
        } catch (Exception ignored) { return false; }
    }

    @UsedByGodot public void clear(String request) {
        Activity activity = getActivity();
        if (request.equals(BridgeState.read(activity).optString("id"))) BridgeState.write(activity, new JSONObject());
    }

    @UsedByGodot public boolean copyPending(String request) {
        final Activity activity = getActivity();
        JSONObject state = BridgeState.read(activity);
        long elapsed = System.currentTimeMillis() - state.optLong("started", 0);
        if (!request.equals(state.optString("id")) || state.optString("prompt").isEmpty() ||
            elapsed < 0 || elapsed > BridgeState.TIMEOUT_MS ||
            !BridgeState.prefs(activity).getBoolean("consent", false)) return false;
        final String prompt = state.optString("prompt");
        BridgeState.phase(activity, request, "review", "Game message copied. Open your actual Dot, paste and review it, then tap Send in ChatGPT. Existing drafts remain yours to manage.");
        activity.runOnUiThread(() -> {
            ClipboardManager clipboard = (ClipboardManager) activity.getSystemService(Activity.CLIPBOARD_SERVICE);
            clipboard.setPrimaryClip(ClipData.newPlainText("Dot World game message", prompt));
        });
        return true;
    }

    @UsedByGodot public void disconnectBridge() {
        Activity activity = getActivity();
        BridgeState.write(activity, new JSONObject());
        BridgeState.prefs(activity).edit().putBoolean("consent", false).commit();
    }
}
