"""Check the vertical alignment of visible 24 pt step badges in a 2x VM movie."""

import argparse
import sys

import cv2
import numpy as np


def badges(image, x):
    # In the dark card the badge has a brighter blue channel than the row.
    strip = image[:, x - 34:x + 34]
    mask = (strip[:, :, 0] > 65).astype(np.uint8)
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    for contour in contours:
        left, top, width, height = cv2.boundingRect(contour)
        if not (40 <= width <= 50 and 40 <= height <= 50 and abs(left + width / 2 - 34) < 6):
            continue
        cx, cy = left + width // 2, top + height // 2
        # White numerals, unlike blue circles, have a strong red component.
        rows, _ = np.where(strip[cy - 18:cy + 19, cx - 15:cx + 16, 2] > 129)
        yield cy, bool(rows.size and abs(rows.mean() - 18) <= 4)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("movie")
    parser.add_argument("columns", nargs="+", type=int, help="badge center x coordinates in pixels")
    args = parser.parse_args()
    capture = cv2.VideoCapture(args.movie)
    frames = samples = failures = 0
    while True:
        ok, frame = capture.read()
        if not ok:
            break
        frames += 1
        for x in args.columns:
            if x < 34 or x + 34 > frame.shape[1]:
                parser.error("badge strip outside the video frame")
            for y, aligned in badges(frame, x):
                samples += 1
                if not aligned:
                    failures += 1
                    print(f"Inspect frame {frames}, badge near ({x}, {y})")
    capture.release()
    print(f"{frames} frames, {samples} detected badges, {failures} suspect")
    return 2 if not samples else int(failures > 0)


if __name__ == "__main__":
    sys.exit(main())
