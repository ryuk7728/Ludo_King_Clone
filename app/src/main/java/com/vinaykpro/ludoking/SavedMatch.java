package com.vinaykpro.ludoking;

import android.content.Context;
import android.content.Intent;
import android.os.Bundle;

import android.util.AtomicFile;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.UUID;

/** One explicit, device-local checkpoint. A different match cannot clear it on completion. */
final class SavedMatch {
    static final String STATE = "savedMatch";
    static final String ID = "savedMatchID";
    private final AtomicFile file;

    SavedMatch(Context context) {
        file = new AtomicFile(new File(context.getNoBackupFilesDir(), "saved-match.json"));
    }

    boolean exists() {
        return file.getBaseFile().exists();
    }

    // Persist primitives and string lists, never version-dependent Parcel data.
    private static JSONObject encode(Bundle values) throws JSONException {
        JSONObject json = new JSONObject();
        for (String key : values.keySet()) {
            Object value = values.get(key);
            if (value instanceof Bundle) json.put(key, encode((Bundle) value));
            else if (value instanceof ArrayList) json.put(key, new JSONArray((ArrayList<?>) value));
            else if (value instanceof String || value instanceof Integer || value instanceof Boolean)
                json.put(key, value);
        }
        return json;
    }

    private static Bundle decode(JSONObject json) throws JSONException {
        Bundle values = new Bundle();
        for (Iterator<String> keys = json.keys(); keys.hasNext();) {
            String key = keys.next();
            Object value = json.get(key);
            if (value instanceof JSONObject) values.putBundle(key, decode((JSONObject) value));
            else if (value instanceof JSONArray) {
                JSONArray array = (JSONArray) value;
                ArrayList<String> list = new ArrayList<>();
                for (int i = 0; i < array.length(); i++) list.add(array.getString(i));
                values.putStringArrayList(key, list);
            } else if (value instanceof Integer) values.putInt(key, (Integer) value);
            else if (value instanceof Boolean) values.putBoolean(key, (Boolean) value);
            else if (value instanceof String) values.putString(key, (String) value);
            else throw new JSONException("Unsupported match value");
        }
        return values;
    }

    void save(Intent launch, Bundle state) throws IOException, JSONException {
        Bundle setup = new Bundle(launch.getExtras());
        setup.remove(STATE);
        setup.putString(ID, UUID.randomUUID().toString());
        JSONObject data = new JSONObject().put("version", 1)
                .put("setup", encode(setup)).put("match", encode(state));
        byte[] bytes = data.toString().getBytes(StandardCharsets.UTF_8);
        FileOutputStream stream = file.startWrite();
        try {
            stream.write(bytes);
            file.finishWrite(stream);
        } catch (IOException failure) {
            file.failWrite(stream);
            throw failure;
        }
        // A failed rename must not send the player away from an unsaved board.
        if (!java.util.Arrays.equals(bytes, file.readFully())) throw new IOException("Save failed");
    }

    private JSONObject read() throws IOException, JSONException {
        JSONObject data = new JSONObject(new String(file.readFully(), StandardCharsets.UTF_8));
        if (data.getInt("version") != 1) throw new JSONException("Unknown match version");
        return data;
    }

    boolean belongsTo(Intent intent) {
        String id = intent.getStringExtra(ID);
        if (id == null || !exists()) return false;
        try {
            return id.equals(read().getJSONObject("setup").getString(ID));
        } catch (IOException | JSONException ignored) {
            return false;
        }
    }

    void clearIfCurrent(Intent intent) {
        if (belongsTo(intent)) file.delete();
    }

    Intent resume(Context context) throws IOException, JSONException {
        JSONObject data = read();
        Bundle setup = decode(data.getJSONObject("setup"));
        Bundle state = decode(data.getJSONObject("match"));
        ArrayList<String> players = state.getStringArrayList("order");
        int face = state.getInt("lastFace");
        int pending = state.getInt("pendingDice");
        int count = setup.getInt("nop");
        if (count < 2 || count > 4 || !setup.containsKey(ID) || state.getBoolean("gameOver")
                || players == null || players.size() < 2 || !players.contains(state.getString("active"))
                || state.getInt("next", -1) < 0 || state.getInt("next") >= players.size()
                || face < 1 || face > 6 || (pending != -1 && pending != face)
                || (pending == -1 && !state.getBoolean("canRoll") && !state.getBoolean("extraRoll"))
                || state.getStringArrayList("removed") == null || state.getStringArrayList("winners") == null)
            throw new JSONException("Invalid saved turn");
        ArrayList<String> seats = new ArrayList<>(players);
        seats.addAll(state.getStringArrayList("removed"));
        seats.addAll(state.getStringArrayList("winners"));
        if (seats.size() != count || new java.util.HashSet<>(seats).size() != count)
            throw new JSONException("Invalid saved seats");
        for (String seat : seats) {
            if (!java.util.Arrays.asList("red", "green", "blue", "yellow").contains(seat))
                throw new JSONException("Unknown player");
            for (int i = 0; i < 4; i++) {
                Bundle piece = state.getBundle(seat + i);
                if (piece == null || piece.getInt("block", -2) < -1 || piece.getInt("block") >= 76
                        || piece.getInt("steps", -1) < 0 || piece.getInt("steps") > 56
                        || piece.getInt("homeSteps", -1) < 0 || piece.getInt("homeSteps") > 6)
                    throw new JSONException("Invalid saved token");
            }
        }
        return new Intent(context, MainActivity.class).putExtras(setup).putExtra(STATE, state);
    }
}
