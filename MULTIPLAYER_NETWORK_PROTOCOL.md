# RD7 LAN protocol

Discovery uses UDP 37672. A guest broadcasts [version, nonce] every 1.8 seconds. Replies echo the nonce with temporary code, title, host, arena, availability and PIN requirement. Results expire after 5.4 seconds. Only local IPv4 destinations are accepted. QR contains RD7, host IP and six hexadecimal code characters separated by colons.

ENet uses UDP 37671. Packets are Godot Variant arrays decoded without object creation. The protocol string is RD7/1.1.0/2. Hello supplies version, optional expected code, player name, optional PIN and reconnect ticket. Welcome provides configuration, names and a random ticket. Lobby, ready, begin, again and end are reliable. Heartbeats measure round trip time.

Movement and action packets carry epoch, round, sequence, observed tick and a unit direction or button mask (1 grab, 2 fake). Movement is unreliable ordered at 20 Hz and on changes. Actions are reliable. Old sequences, nonfinite or oversized directions, wrong epochs and out-of-window ticks are ignored. Motion expires after 15 silent simulation steps. Clients cannot assign outcomes.

Frame payloads contain 25 signed integers. The first 13 are epoch, serial, round, phase, countdown, tick, carrier, pickup tick, both scores, acknowledged movement, reason and winning seat. Each side adds position and velocity at hundredth precision, miss cooldown and fake ticks. Routine frames are unreliable ordered. State transitions and action frames are reliable. End includes the match ID, counters, elapsed ticks and interruptions. A stale serial cannot overwrite newer state.

Use trusted networks. ENet traffic including PIN and ticket is unencrypted. A room PIN limits casual joining and provides no protection against interception.
