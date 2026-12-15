package lol.luls.dotworld.bridge;

import android.accessibilityservice.AccessibilityService;
import android.content.Intent;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.accessibility.AccessibilityEvent;
import android.view.accessibility.AccessibilityNodeInfo;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.json.JSONObject;

/** Restricted to ChatGPT; no screen screenshots, global events, clicks or credential access. */
public final class DotAccessibilityService extends AccessibilityService {
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final Runnable scan = this::inspect;
    private String candidate = "";
    private long candidateSince;

    @Override public void onAccessibilityEvent(AccessibilityEvent event) {
        if (!BridgeState.CHATGPT.contentEquals(event.getPackageName() == null ? "" : event.getPackageName())) return;
        handler.removeCallbacks(scan);
        handler.postDelayed(scan, 500);
    }

    @Override public void onInterrupt() { handler.removeCallbacks(scan); }
    @Override public void onDestroy() { handler.removeCallbacks(scan); super.onDestroy(); }

    private void inspect() {
        JSONObject state = BridgeState.read(this);
        if (!BridgeState.active(this, state) || !DotWorldBridge.trustedPackage(this)) return;
        AccessibilityNodeInfo root = getRootInActiveWindow();
        if (root == null || !BridgeState.CHATGPT.contentEquals(root.getPackageName() == null ? "" : root.getPackageName())) return;
        List<AccessibilityNodeInfo> nodes = new ArrayList<>();
        collect(root, nodes, 0);
        String id = state.optString("id");
        if (state.optString("phase").equals("opening")) {
            List<AccessibilityNodeInfo> composers = new ArrayList<>();
            for (AccessibilityNodeInfo node : nodes) if (composer(node)) composers.add(node);
            if (composers.size() != 1) {
                // Login, unsupported layout or ambiguous UI: never guess.
                if (System.currentTimeMillis() - state.optLong("started") > 15000)
                    BridgeState.phase(this, id, "opening", "Waiting for your Dot's message box. Sign in and check that ChatGPT opened your Dot. This screen layout may be unsupported; no fields have been changed.");
                return;
            }
            AccessibilityNodeInfo editor = composers.get(0);
            CharSequence draft = editor.getText();
            if (draft != null && draft.length() > 0) {
                BridgeState.phase(this, id, "blocked", "ChatGPT already has a draft. It was left untouched. Return to Dot World and stop waiting before trying again.");
                return;
            }
            // Persist before mutation. Process death must never fill or send twice.
            BridgeState.phase(this, id, "review", "Review the game message in your Dot conversation and tap Send in ChatGPT. Return to Dot World after the reply.");
            Bundle args = new Bundle();
            args.putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, state.optString("prompt"));
            if (!editor.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)) {
                BridgeState.phase(this, id, "blocked", "ChatGPT did not accept the prepared message. No send was attempted.");
            }
            return;
        }
        StringBuilder joined = new StringBuilder();
        String response = "";
        for (AccessibilityNodeInfo node : nodes) {
            if (node.isPassword() || node.isEditable() || !node.isVisibleToUser()) continue;
            CharSequence text = node.getText();
            if (text == null || text.length() > 32000) continue;
            String value = text.toString();
            if (joined.length() + value.length() < 64000) joined.append(value).append('\n');
            String match = matchingObject(value, id);
            if (!match.isEmpty()) response = match;
        }
        if (response.isEmpty()) response = matchingObject(joined.toString(), id);
        if (response.isEmpty()) { candidate = ""; return; }
        if (!response.equals(candidate)) {
            candidate = response;
            candidateSince = android.os.SystemClock.elapsedRealtime();
            handler.postDelayed(scan, 1800);
            return;
        }
        if (android.os.SystemClock.elapsedRealtime() - candidateSince < 1500) {
            handler.postDelayed(scan, 1800);
            return;
        }
        try {
            state = BridgeState.read(this);
            if (!id.equals(state.optString("id")) || !BridgeState.active(this, state)) return;
            state.put("reply", new JSONObject(response)).put("phase", "received")
                .put("detail", "Matching reply captured from the signed-in ChatGPT app. Return to Dot World.");
            state.remove("prompt");
            BridgeState.write(this, state);
            // Never steal focus from another app. The player returns using Android's normal app switcher.
        } catch (Exception ignored) { }
    }

    private static boolean composer(AccessibilityNodeInfo node) {
        if (!node.isEditable() || node.isPassword() || !node.isVisibleToUser() || !node.isEnabled()) return false;
        if ((node.getInputType() & InputType.TYPE_TEXT_FLAG_MULTI_LINE) == 0) return false;
        String hint = String.valueOf(node.getHintText()).toLowerCase(Locale.ROOT);
        String desc = String.valueOf(node.getContentDescription()).toLowerCase(Locale.ROOT);
        // English layout initially. A changed/localized UI must fail closed.
        return hint.contains("message") || hint.contains("ask") || desc.contains("message");
    }

    private static void collect(AccessibilityNodeInfo node, List<AccessibilityNodeInfo> output, int depth) {
        if (node == null || depth > 40 || output.size() >= 500 || node.isPassword()) return;
        output.add(node);
        for (int i = 0; i < node.getChildCount() && output.size() < 500; i++) collect(node.getChild(i), output, depth + 1);
    }

    static String matchingObject(String text, String id) {
        // A structured reply can be fenced or surrounded by normal app chrome.
        // Walk balanced objects while respecting JSON string quoting; bounded input only.
        if (text.length() > 64000) return "";
        boolean quoted = false, escape = false;
        int depth = 0, start = -1;
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (quoted) {
                if (escape) escape = false;
                else if (c == '\\') escape = true;
                else if (c == '"') quoted = false;
                continue;
            }
            if (c == '"' && depth > 0) quoted = true;
            else if (c == '{') {
                if (depth++ == 0) start = i;
                if (depth > 32) return "";
            }
            else if (c == '}' && depth > 0 && --depth == 0) {
                try {
                    String raw = text.substring(start, i + 1);
                    JSONObject json = new JSONObject(raw);
                    Object body = json.opt("text");
                    if (id.equals(json.opt("request_id")) && "actual_chatgpt_dot".equals(json.opt("source")) &&
                        body instanceof String && !((String) body).trim().isEmpty() && ((String) body).length() <= 16000) return raw;
                } catch (Exception ignored) { }
            }
        }
        return "";
    }
}
