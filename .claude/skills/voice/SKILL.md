---
name: voice
description: "Toggle voice mode (piper TTS) on/off, check status, or play a test phrase"
allowed-tools:
  - Bash
argument-hint: "[on|off|status|test]"
---

<objective>
Manage the local TTS voice-mode toggle. When ON, the Stop hook reads Claude's substantive responses aloud using piper. When OFF, no audio. Includes an instant interrupt — any new user message kills in-flight playback.
</objective>

<context>
- Toggle file: `~/.claude/state/voice/enabled` (existence = on)
- Engine: piper at `~/.claude/voice/bin/piper`
- Voice: `~/.claude/voice/models/en_US-amy-medium.onnx`
- Hooks: Stop → `~/.claude/hooks/voice/speak.sh`, UserPromptSubmit → `~/.claude/hooks/voice/interrupt.sh`
- Min length filter: 200 chars (short responses skipped)
- Markdown / code blocks / long paths are stripped by `~/.claude/hooks/voice/preprocess.py` before speaking
</context>

<process>

Parse the user's argument. If no argument is given, default to `status`.

### `/voice on`
Run:
```
mkdir -p ~/.claude/state/voice && touch ~/.claude/state/voice/enabled
```
Then confirm to the user: **"Voice mode ON. I'll read responses longer than ~200 chars. Type any prompt to interrupt mid-speech."**

### `/voice off`
Run:
```
find ~/.claude/state/voice/enabled -delete 2>/dev/null; bash ~/.claude/hooks/voice/interrupt.sh < /dev/null
```
Then confirm: **"Voice mode OFF. Any in-progress speech killed."**

### `/voice status`
Run:
```
if [ -f ~/.claude/state/voice/enabled ]; then echo "ON"; else echo "OFF"; fi
if [ -f ~/.claude/state/voice/speaking.pid ]; then echo "currently speaking (pid $(cat ~/.claude/state/voice/speaking.pid))"; fi
```
Report what it printed plus the voice model path on one line. Don't speak about the speaking PID unless one is present.

### `/voice test`
Play a one-sentence sample to verify audio routing — bypasses the toggle and length filter:
```
mkdir -p ~/.claude/state/voice
echo "Voice mode is working. This is the Amy medium voice from piper, running locally on your machine." > ~/.claude/state/voice/current-text.txt
setsid nohup bash ~/.claude/hooks/voice/speak-runner.sh ~/.claude/state/voice/current-text.txt </dev/null >/dev/null 2>&1 &
disown
```
Then tell the user: **"Playing test phrase. If you don't hear anything, check audio output (aplay/pulse) — piper is silent on success."**

### Any other argument
Print usage:
> "Usage: /voice [on|off|status|test]"

</process>

<runtime_note>
This is a one-shot toggle skill — no loop, no state machine. After running the chosen command and confirming, return control to the user immediately.
</runtime_note>
