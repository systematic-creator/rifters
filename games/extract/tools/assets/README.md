# Asset tools

See [the asset pipeline](../../docs/asset-pipeline.md). Tested with Blender 4.2 LTS.

```sh
# Build the procedural batch: FBX, OBJ previews, tiles and triangle counts.
blender -b --python games/extract/tools/assets/build_batch.py -- /tmp/batch
python3 games/extract/tools/assets/compose_sheet.py /tmp/batch /tmp/sheet.png   # needs Pillow

# Check what an upload would send. Uploads nothing.
python3 games/extract/tools/assets/upload.py games/extract/tools/assets/batch1 --keys all --dry-run

# Offline tests for the uploader.
python3 games/extract/tools/assets/test_upload.py
```

- `batch1/` holds the files for upload. `batch1.json` lists their triangle counts.
- The `upload-assets` workflow does the real upload, only from `main` and only after the
  owner approves the preview sheet.
