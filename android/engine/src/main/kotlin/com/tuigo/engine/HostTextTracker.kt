package com.tuigo.engine

/**
 * Tracks the tail of the host text that this IME itself wrote.
 *
 * Android apps deliver onUpdateSelection asynchronously and may report
 * intermediate cursor positions for one batch of edits. Resetting the engine
 * on every such callback loses the current word, so marks typed afterwards
 * are committed literally (for example "chinhs" stays "chinhs"). Instead the
 * IME compares the real text before the cursor with this expected tail right
 * before a key is processed. A mismatch then means a genuine external edit
 * or cursor move, not an echo of our own delete/commit batch.
 */
class HostTextTracker(private val limit: Int = 64) {
    private var tail = ""
    private var known = false
    private var readable = true

    /** The window of text needed to verify [tail] against the host. */
    val windowSize: Int get() = limit

    /** False when the last host read was null or obviously incomplete. */
    val hostTextReadable: Boolean get() = readable

    /** Forget the expected tail without treating the next read as a change. */
    fun reset() {
        tail = ""
        known = false
    }

    /** Start tracking a fresh word whose expected tail is empty. */
    fun startFresh() {
        tail = ""
        known = true
    }

    /** Seed from the host field, for example when the keyboard is shown. A
     *  null reading means the field hides its text, so stay unknown. */
    fun adopt(hostBeforeCursor: String?) {
        if (hostBeforeCursor == null) {
            readable = false
            reset()
            return
        }
        readable = true
        tail = hostBeforeCursor.takeLast(limit)
        known = true
    }

    /** Record a text edit this IME just performed. */
    fun committed(backs: Int, out: CharSequence) {
        if (!known) return
        if (backs > 0) tail = tail.dropLast(minOf(backs, tail.length))
        if (out.isNotEmpty()) tail = (tail + out).takeLast(limit)
    }

    /**
     * Verify the host state right before handling a new key.
     *
     * Returns true only when the host text before the cursor no longer ends
     * with what this IME produced, so the engine must restart its word.
     * A null reading means the field does not expose its text (password or a
     * restricted web field), so it must not reset the engine.
     */
    fun sync(hostBeforeCursor: String?, hostCursor: Int = -1): Boolean {
        if (hostBeforeCursor == null) {
            readable = false
            return false
        }
        // When fewer than `limit` units come back, the result should equal
        // the cursor position. A shorter reading means the host returned
        // stale/incomplete text, not that the field became empty. Treating it
        // as authoritative would restart the engine on every key.
        val complete = !(hostCursor >= 0 && hostBeforeCursor.length < limit &&
            hostBeforeCursor.length != hostCursor)
        if (!complete) {
            // Asynchronous selection echoes can leave hostCursor stale while
            // the returned text is already correct. If it still ends with our
            // expected tail, keep the word and stay readable so the selection
            // fallback does not reset the engine.
            if (known && tail.isNotEmpty() && hostBeforeCursor.endsWith(tail)) {
                readable = true
                return false
            }
            readable = false
            return false
        }
        if (hostCursor < 0 && hostBeforeCursor.isEmpty() && tail.isNotEmpty()) {
            readable = false
            return false
        }
        readable = true
        if (!known) {
            adopt(hostBeforeCursor)
            return false
        }
        if (tail.isEmpty()) {
            if (hostBeforeCursor.isEmpty()) return false
            adopt(hostBeforeCursor)
            return true
        }
        if (hostBeforeCursor.endsWith(tail)) return false
        adopt(hostBeforeCursor)
        return true
    }
}
