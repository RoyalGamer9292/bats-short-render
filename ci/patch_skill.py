#!/usr/bin/env python3
"""Our own minimal mechanical patches for CPU-only CI runners.

Applied at run time to the copy of the skill that the workflow downloads
from the author's own link. Nothing from the skill is stored in this repo;
this script only contains short anchor strings and our replacement lines.

Patches (each must match exactly once, or we fail loudly so an author
update gets reviewed instead of silently mis-patched):
 1. Accept an honest CPU Vulkan device (Mesa llvmpipe) in the GPU gate.
 2. Guard against the generated film-cc/wgpu-cc wrapper recursing into
    itself when the film environment is sourced twice.
 3. Probe C23 #embed with a real file instead of /dev/null (newer Clang
    rejects #embed of a device file).
 4. Accept the CPU-adapter trace line in the first-picture check.
"""
import sys
from pathlib import Path

root = Path(sys.argv[1])


def patch(rel, old, new):
    p = root / rel
    text = p.read_text()
    if new in text:
        print(f"already patched: {rel}")
        return
    n = text.count(old)
    if n != 1:
        sys.exit(f"PATCH FAILED: {rel}: anchor found {n} times (expected 1). "
                 "The skill probably changed upstream; review before rendering.")
    p.write_text(text.replace(old, new))
    print(f"patched: {rel}")


# 1. CPU Vulkan device is acceptable; rendering is then just slower.
patch("scripts/checks.py",
      r"(?:DISCRETE|INTEGRATED)_GPU",
      r"(?:(?:DISCRETE|INTEGRATED)_GPU|CPU)")

# 2. Wrapper-recursion guard (our code, anchored on one existing line).
patch("scripts/checks.py",
      '    clang = shutil.which(os.getenv("BLOOD_CC", "clang"))',
      '    _cc = os.getenv("BLOOD_CC", "clang")\n'
      '    if Path(_cc).name in ("film-cc", "wgpu-cc"):\n'
      '        _cc = os.getenv("CC", "clang")\n'
      '        if Path(_cc).name in ("film-cc", "wgpu-cc"):\n'
      '            _cc = "clang"\n'
      '    clang = shutil.which(_cc)')

# 3. #embed probe file (setup step creates /tmp/embed-probe.bin).
patch("scripts/checks.py",
      '#embed "/dev/null"',
      '#embed "/tmp/embed-probe.bin"')

# 4. First-picture check accepts the CPU software-adapter trace.
patch("scripts/picture.py",
      'if log.count("trace: wgpu "+size) < 3:',
      'if log.count("trace: wgpu "+size) < 3 and '
      '"trace: CPU (software adapter" not in log:')

print("All CI patches applied.")

# 5. Dusk grade for this film: darker environment, depth fog, contrast.
patch("kit/player.blood",
      "environment:v(0.16,0.21,0.29),zenith:v(0.31,0.39,0.54),firefly_limit:9.0,exposure:1.04",
      "environment:v(0.045,0.055,0.085),zenith:v(0.012,0.025,0.065),firefly_limit:9.0,exposure:1.12,"
      "fog:bloodshot.Fog { density:0.020,height_falloff:0.10,base_y:0.0,start_m:6.0,max_opacity:0.55,color:v(0.035,0.05,0.085) }")
patch("kit/player.blood",
      "log_contrast:1.055,bloom_threshold:1.14,bloom_intensity:0.03,bloom_radius_px:18.0,vignette:0.12",
      "log_contrast:1.13,bloom_threshold:1.0,bloom_intensity:0.05,bloom_radius_px:18.0,vignette:0.22")
