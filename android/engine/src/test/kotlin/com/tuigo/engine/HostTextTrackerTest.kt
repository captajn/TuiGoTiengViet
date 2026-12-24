package com.tuigo.engine

import kotlin.test.Test
import kotlin.test.assertFalse
import kotlin.test.assertTrue

class HostTextTrackerTest {
    @Test
    fun ownEditsDoNotLookExternal() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        tracker.committed(3, "ính")
        assertFalse(tracker.sync("chính"), "the committed replacement is our own edit")
    }

    @Test
    fun literalSuffixMeansTheHostChanged() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        tracker.committed(3, "ính")
        assertTrue(tracker.sync("chinhs"), "a literal s means the host no longer matches our word")
        assertFalse(tracker.sync("chinhs"), "the new tail is adopted after the reset")
    }

    @Test
    fun unsupportedTextFieldKeepsTheWord() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        assertFalse(tracker.sync(null), "hidden host text must not reset the engine")
        assertFalse(tracker.hostTextReadable)
        tracker.committed(3, "ính")
        assertFalse(tracker.sync(null))
    }

    @Test
    fun incompleteReadingIsNotAnExternalChange() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        assertFalse(tracker.sync("", hostCursor = 5), "empty text with a non-zero cursor is incomplete")
        assertFalse(tracker.hostTextReadable)
        tracker.committed(3, "ính")
        assertFalse(tracker.sync("", hostCursor = 5))
        assertFalse(tracker.sync("chính", hostCursor = 5), "a complete reading matches again")
        assertTrue(tracker.hostTextReadable)
    }

    @Test
    fun staleCursorWithMatchingTailStaysReadable() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        assertFalse(tracker.sync("chinh", hostCursor = 3), "stale cursor must not reset a matching word")
        assertTrue(tracker.hostTextReadable)
        assertTrue(tracker.sync("chinhs", hostCursor = 6), "a complete mismatch still signals a host change")
    }

    @Test
    fun realDeletionToEmptyIsDetected() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        assertTrue(tracker.sync("", hostCursor = 0))
        assertTrue(tracker.hostTextReadable)
        assertFalse(tracker.sync("", hostCursor = 0))
    }

    @Test
    fun resetAdoptsWithoutSignallingChange() {
        val tracker = HostTextTracker()
        tracker.adopt("chinh")
        tracker.reset()
        assertFalse(tracker.sync("other"), "explicit resets already restarted the engine")
        assertTrue(tracker.sync("other!"), "later external edits are detected again")
    }

    @Test
    fun tailIsCappedToTheWindow() {
        val tracker = HostTextTracker(limit = 4)
        tracker.adopt("abcdef")
        assertFalse(tracker.sync("abcdef"))
        tracker.committed(0, "g")
        assertFalse(tracker.sync("abcdefg"))
        assertTrue(tracker.sync("abcdefx"))
        assertFalse(tracker.sync("abcdefx"))
    }
}
