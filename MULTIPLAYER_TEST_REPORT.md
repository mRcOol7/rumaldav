# Phase 7 desktop network report

PASS for the completed Windows two-process run of tests/verify_lan.gd. Host and guest used separate Godot processes on the same PC. Discovery, wrong PIN rejection, joining, ready, fake, grab, tag, escape, scoring, rematches, interruption while carrying, reconnect and host shutdown were exercised. The host also injected invalid movement and a fabricated score.

The harness delayed each direction by 20, 50, 100 and 200 ms, each with 1%, 5% and 10% random drops on unreliable sends. Reliable traffic was delayed. These are application-level simulations. The original scripted runner overshot at 200 ms and the shutdown timeout was too short. The repeated run used proportional steering at high delay and a longer harness deadline.

    PASS 12 results, dropped 121 fake true
    PASS 12 results, dropped 83 fake true

Both processes checked expected scores and catch/escape totals. This run predates final UI integration and additional packet validation. It does not prove continuous frame agreement.

UNVERIFIED for two Android phones, camera decoding, simultaneous grabs over LAN, explicit duplicate action injection, isolated hotspots, real radio loss, long sessions and full regression suite in this revision. Further testing deferred at user request. RD-04 remains pending human approval.
