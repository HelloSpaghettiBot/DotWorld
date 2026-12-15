package lol.luls.dotworld.bridge;

import android.app.Instrumentation;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.net.Uri;
import android.os.Bundle;
import org.json.JSONObject;

/** Isolated emulator instrumentation. No real messages or account login. */
public final class BridgeInstrumentation extends Instrumentation {
    private int passed;
    private boolean expectedInstalled;
    private void check(boolean value, String label) {
        if (!value) throw new AssertionError(label);
        passed++;
    }

    @Override public void onCreate(Bundle args) {
        expectedInstalled = args.getString("chatgpt", "false").equals("true");
        start();
    }

    @Override public void onStart() {
        Bundle result = new Bundle();
        try {
            android.content.Context context = getTargetContext();
            String id = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa";
            String json = new JSONObject().put("source", "actual_chatgpt_dot").put("request_id", id)
                .put("text", "Synthetic native parser test: braces { } and a quote \".").toString();
            check(DotAccessibilityService.matchingObject(json, id).equals(json), "matching JSON");
            check(DotAccessibilityService.matchingObject("```json\n" + json + "\n```", id).equals(json), "fenced JSON");
            check(DotAccessibilityService.matchingObject("App chrome\n" + json + "\nCopy", id).equals(json), "app chrome");
            check(DotAccessibilityService.matchingObject(json, "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb").isEmpty(), "request isolation");
            check(DotAccessibilityService.matchingObject(json.substring(0, json.length() - 1), id).isEmpty(), "streaming partial");
            check(DotAccessibilityService.matchingObject(json.replace("actual_chatgpt_dot", "other"), id).isEmpty(), "source protocol");
            check(DotAccessibilityService.matchingObject("Set request_id to " + id + ", text to your answer", id).isEmpty(), "outgoing prompt cannot be reply");
            check(DotAccessibilityService.matchingObject("x".repeat(64001), id).isEmpty(), "input bound");
            check(DotWorldBridge.trustedPackage(context) == expectedInstalled, "actual package signer pin");
            ServiceInfo service = context.getPackageManager().getServiceInfo(new ComponentName(context, DotAccessibilityService.class), 0);
            check("android.permission.BIND_ACCESSIBILITY_SERVICE".equals(service.permission), "service cannot be bound by arbitrary apps");
            check(service.exported, "Android can discover the protected service");
            if (expectedInstalled) {
                Intent route = new Intent(Intent.ACTION_VIEW, Uri.parse("https://chatgpt.com/dots")).setPackage(BridgeState.CHATGPT);
                check(route.resolveActivity(context.getPackageManager()) != null, "actual ChatGPT Dot route resolves");
            }
            BridgeState.prefs(context).edit().clear().commit();
            JSONObject pending = new JSONObject().put("id", id).put("phase", "opening").put("started", System.currentTimeMillis());
            BridgeState.write(context, pending);
            check(!BridgeState.active(context, pending), "no default accessibility consent");
            BridgeState.prefs(context).edit().putBoolean("consent", true).commit();
            check(BridgeState.active(context, pending), "explicit consent activates pending request");
            BridgeState.phase(context, "other", "review", "wrong request");
            check(BridgeState.read(context).optString("phase").equals("opening"), "stale phase cannot change pending request");
            pending.put("started", System.currentTimeMillis() - BridgeState.TIMEOUT_MS - 1);
            BridgeState.write(context, pending);
            check(!BridgeState.active(context, pending) && BridgeState.read(context).optString("phase").equals("expired"), "durable expiry without resend");
            BridgeState.prefs(context).edit().clear().commit();
            result.putInt("passed", passed);
            result.putBoolean("actual_dot_roundtrip", false);
            finish(android.app.Activity.RESULT_OK, result);
        } catch (Throwable error) {
            result.putString("failure", error.toString());
            result.putInt("passed", passed);
            finish(android.app.Activity.RESULT_CANCELED, result);
        }
    }
}
