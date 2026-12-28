"""Render real simulator frames into the ignored build folder for visual review."""

import multiprocessing
import sys
from pathlib import Path

from gui_check import QTimer, main


def render(app, win, bridge, session, service, engine):
    output = Path("build/screens")
    output.mkdir(parents=True, exist_ok=True)

    def steps():
        for size in sys.argv[1:] or ["1380x900"]:
            win.resize(*map(int, size.split("x")))
            win.setProperty("page", 0)
            yield 700
            service.send("sim", [9, 4, 128, 834, 76, 362])
            yield 310
            for page in range(9):
                if page:
                    win.setProperty("page", page)
                    yield 460
                assert win.grabWindow().save(str(output / f"{size}-{page}.png"))
        app.quit()

    screens = steps()

    def advance():
        try:
            QTimer.singleShot(next(screens), advance)
        except StopIteration:
            pass

    QTimer.singleShot(250, advance)
    QTimer.singleShot(20000 * max(1, len(sys.argv) - 1), lambda: app.exit(2))


if __name__ == "__main__":
    multiprocessing.freeze_support()
    sys.exit(main(render))
