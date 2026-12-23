#!/usr/bin/env python3
"""Upload games/extract/art/item-icons/*.png as Open Cloud Image assets.

Thin wrapper around upload_ui_icons.py for the inventory-icon pack. The API key
is read from ROBLOX_API_KEY and is never printed.

Usage (repo root):
  source ~/.secrets/roblox.env
  python3 studio/tools/upload_item_icons.py
"""
from __future__ import annotations

import sys
from pathlib import Path

# Allow `python3 studio/tools/upload_item_icons.py` from the repo root.
sys.path.insert(0, str(Path(__file__).resolve().parent))
import upload_ui_icons  # noqa: E402

if __name__ == "__main__":
    sys.exit(upload_ui_icons.main(["items", *sys.argv[1:]]))
