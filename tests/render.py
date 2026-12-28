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
            win.setProperty("demo", True)
            yield 3900 if size.startswith("1380") else 1200
            for page in range(9):
                if page:
                    win.setProperty("page", page)
                    yield 360
                assert win.grabWindow().save(str(output / f"{size}-{page}.png"))
        app.quit()

    screens = steps()

    def advance():
        try:
            QTimer.singleShot(next(screens), advance)
        except StopIteration:
            pass

    QTimer.singleShot(250, advance)
    QTimer.singleShot(35000, lambda: app.exit(2))


if __name__ == "__main__":
    multiprocessing.freeze_support()
    sys.exit(main(render))
