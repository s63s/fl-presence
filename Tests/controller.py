import sys
from types import SimpleNamespace
from pathlib import Path
for name in ('device', 'ui', 'mixer', 'transport'):
    sys.modules[name] = SimpleNamespace()
exec((Path(__file__).resolve().parents[1] / "device_FLPresence.py").read_text())
device.isAssigned = lambda: True
device.midiOutMsg = lambda msg: out.append(msg)
ui.getFocusedFormCaption = lambda: 'Rendering audio' if expected == 7 else ''
ui.getHintMsg = lambda: ''
ui.getFocused = lambda i: i+1 == expected
mixer.getCurrentTempo = lambda: raw
transport.isPlaying = lambda: expected in (5,6)
transport.isRecording = lambda: expected == 5
for expected in range(8):
    for raw, decoded in [(0,0),(128.5,1285),(128500,1285),(10000,100),(522000,5220)]:
        out = []
        OnInit()
        OnIdle()
        assert len(out) == 1
        msg = out[0]
        assert msg & 255 == 224 + expected
        assert ((msg >> 8) & 127) + 128*(msg >> 16) == decoded
print("40 MIDI cases passed")
