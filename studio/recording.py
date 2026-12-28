"""Bounded, in-memory telemetry. Replay is available in the simulator only."""

import csv
from time import monotonic


class Recording:
    columns = ("ms", "wheel_fraction", "buttons", "A0", "A1", "A2", "A3", "angle_deg", "output")
    limit = 120_000

    def __init__(self):
        self.rows = []
        self.recording = self.playing = False
        self.elapsed = self.index = 0

    def start(self):
        self.rows.clear()
        self.start_time = monotonic()
        self.recording = True
        self.elapsed = 0

    def stop(self, send):
        if self.playing:
            send("replay", False)
        self.playing = self.recording = False
        self.elapsed = 0

    def play(self, send, speed):
        if len(self.rows) < 2:
            raise ValueError("Record a longer run first")
        self.speed = speed
        self.start_time = monotonic()
        self.index = 0
        self.playing = True
        send("replay", True)

    def update(self, frame, send):
        if self.recording or self.playing:
            self.elapsed = round((monotonic() - self.start_time) * 1000)
        if self.recording:
            if not frame["online"] or self.elapsed >= self.limit or len(self.rows) >= 8000:
                self.stop(send)
            else:
                self.rows.append(
                    (
                        self.elapsed,
                        round(frame["inputX"], 6),
                        frame["mask"],
                        *(frame["raw"].get(f"A{i}", 0) for i in range(4)),
                        round(frame["angle"], 3),
                        round(frame["value"], 6),
                    )
                )
        elif self.playing:
            if not frame["sim"] or frame.get("paused") or self.index == len(self.rows):
                self.stop(send)
            else:
                while (
                    self.index < len(self.rows)
                    and self.rows[self.index][0] <= self.elapsed * self.speed
                ):
                    row = self.rows[self.index]
                    send("sample", (row[1], [0, *row[2:7]]))
                    self.index += 1
        frame.update(
            recording=self.recording,
            replay=self.playing,
            duration=self.rows[-1][0] if self.rows else 0,
            frames=len(self.rows),
            playhead=self.elapsed * self.speed if self.playing else 0,
        )

    def export(self, path):
        with open(path, "w", newline="", encoding="utf-8") as file:
            writer = csv.writer(file)
            writer.writerow(self.columns)
            writer.writerows(self.rows)
