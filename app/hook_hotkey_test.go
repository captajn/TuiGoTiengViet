package main

import "testing"

// The settings box used to store whatever character was typed, but the hook
// compares virtual-key codes. '`' is 96, which is VK_NUMPAD0, so numpad 0 was
// swallowed as the toggle hotkey. Only A-Z / 0-9 may be stored.
func TestHotkeyVkFromChar(t *testing.T) {
	cases := []struct {
		in   uint16
		want int
	}{
		{'z', 'Z'},
		{'Z', 'Z'},
		{'a', 'A'},
		{'0', '0'},
		{'9', '9'},
		{'`', 0},
		{'~', 0},
		{'-', 0},
		{' ', 0},
		{0, 0},
	}
	for _, tc := range cases {
		if got := hotkeyVkFromChar(tc.in); got != tc.want {
			t.Errorf("hotkeyVkFromChar(%#x) = %#x, want %#x", tc.in, got, tc.want)
		}
	}
}

// Old inis could hold a raw character code or a key with no modifier. Loading
// must repair both: 96 would swallow numpad 0, and a bare Z would make "z"
// untypable everywhere.
func TestSanitizeHotkeyRepairsLegacyValues(t *testing.T) {
	cases := []struct {
		name     string
		mods, vk int
		wantMods int
		wantVk   int
	}{
		{"raw character code is dropped", 0, 96, 0, 0},
		{"lowercase letter is normalised", 4, 'z', 4, 'Z'},
		{"bare key gains Ctrl", 0, 'Z', 1, 'Z'},
		{"valid hotkey is untouched", 4, 'Z', 4, 'Z'},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			setupAppModeTest(t)
			cfg.HotkeyMods, cfg.HotkeyVk = tc.mods, tc.vk
			sanitizeHotkey()
			if cfg.HotkeyMods != tc.wantMods || cfg.HotkeyVk != tc.wantVk {
				t.Fatalf("got mods=%#x vk=%#x, want mods=%#x vk=%#x",
					cfg.HotkeyMods, cfg.HotkeyVk, tc.wantMods, tc.wantVk)
			}
		})
	}
}

// The reported ini snapshot (HotkeyMods=0, HotkeyVk=96) must load as "no
// hotkey" so the numpad 0 types again.
func TestLegacyIniDoesNotHijackNumpadZero(t *testing.T) {
	got := loadConfigForTest(t, map[string]string{
		"HotkeyMods": "0",
		"HotkeyVk":   "96",
	})
	if got.HotkeyVk != 0 {
		t.Fatalf("legacy HotkeyVk=96 must be dropped, got %#x", got.HotkeyVk)
	}
	focusAppForTest("notepad.exe", appSpec{im: -1})
	if handleKeyDown(&kbdLLHookStruct{vkCode: VK_NUMPAD0, scanCode: 0x52}) {
		t.Fatal("numpad 0 must pass through, not be swallowed as a hotkey")
	}
}

// A letter hotkey without a modifier must never swallow that letter — the
// reported "set Ctrl+Shift+Z but typing z is locked". With a modifier the
// hotkey still fires.
func TestBareLetterHotkeyDoesNotSwallow(t *testing.T) {
	setupAppModeTest(t)
	focusAppForTest("notepad.exe", appSpec{im: -1})

	cfg.HotkeyMods, cfg.HotkeyVk = 0, 'Z'
	if handleKeyDown(&kbdLLHookStruct{vkCode: 'Z'}) {
		t.Fatal("a hotkey with no modifier must not swallow plain z")
	}

	cfg.HotkeyMods = 1
	gCtrlHeld = true
	if !handleKeyDown(&kbdLLHookStruct{vkCode: 'Z'}) {
		t.Fatal("Ctrl+Z must still fire the configured hotkey")
	}
}
