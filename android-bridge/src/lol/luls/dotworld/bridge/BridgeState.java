package lol.luls.dotworld.bridge;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;

/** Private, durable handoff state. Contains game messages, never login material. */
final class BridgeState {
    static final String CHATGPT = "com.openai.chatgpt";
    static final long TIMEOUT_MS = 15 * 60 * 1000L;
    private BridgeState() {}

    static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences("dotworld_chatgpt_bridge", Context.MODE_PRIVATE);
    }

    static synchronized JSONObject read(Context context) {
        try { return new JSONObject(prefs(context).getString("pending", "{}")); }
        catch (Exception ignored) { return new JSONObject(); }
    }

    static synchronized boolean write(Context context, JSONObject value) {
        return prefs(context).edit().putString("pending", value.toString()).commit();
    }

    static synchronized void phase(Context context, String request, String phase, String detail) {
        JSONObject state = read(context);
        if (!request.equals(state.optString("id"))) return;
        try {
            state.put("phase", phase);
            state.put("detail", detail);
            write(context, state);
        } catch (Exception ignored) { /* JSON contains only literal strings. */ }
    }

    static boolean active(Context context, JSONObject state) {
        if (!prefs(context).getBoolean("consent", false)) return false;
        String phase = state.optString("phase");
        if (!phase.equals("opening") && !phase.equals("review")) return false;
        long elapsed = System.currentTimeMillis() - state.optLong("started", 0);
        if (elapsed < 0 || elapsed > TIMEOUT_MS) {
            phase(context, state.optString("id"), "expired", "Reply wait expired. No message was resent. Return to Dot World.");
            return false;
        }
        return true;
    }
}
