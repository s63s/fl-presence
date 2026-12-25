# name=FL Presence
# supportedDevices=FL Presence
import device
import transport
import ui
import time
import mixer

last = None
due = 0
heartbeat = 0

def OnInit():
    global last, due
    last = None
    due = 0
    OnIdle()

def OnIdle():
    global last, due, heartbeat
    now = time.monotonic()
    if now < due:
        return
    due = now + 0.75
    if not device.isAssigned():
        return
    mode = 0
    caption = (ui.getFocusedFormCaption() or '').lower()
    hint = (ui.getHintMsg() or '').lower()
    if caption.startswith(('rendering ', 'exporting ', 'render to ', 'rendering:', 'rendering…')) or hint.startswith(('rendering:','rendering audio','exporting audio')):
        mode = 7
    elif transport.isPlaying():
        mode = 5 if transport.isRecording() else 6
    else:
        for index in range(4):
            if ui.getFocused(index):
                mode = index + 1
                break
    try:
        raw = mixer.getCurrentTempo()
        bpm = round(raw / 100 if raw >= 10000 else raw * 10)
        if not 100 <= bpm <= 5220:
            bpm = 0
    except Exception:
        bpm = 0
    if last != (mode, bpm) or now >= heartbeat:
        device.midiOutMsg(0xE0 | mode | ((bpm & 127) << 8) | ((bpm >> 7) << 16))
        last = (mode, bpm)
        heartbeat = now + 5
