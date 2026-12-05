"""The most zx_camera may cost in `make perf`, per device as its reports name
it: the medians of the passes are held against it, and against the limits of
every device in tool/perf.py.

Made by `python3 tool/perf.py --budget REPORT...` from the reports named below,
of build/perf/: 20 % over what was measured. Make them again when the costs
change for good.
"""
BUDGETS = {
    # Pixel 4a, Android 13, 2026-12-06: 0A051JEC209559-20261206-002743-*.json.
    'Google Pixel 4a': {
        'none': dict(cpuPercent=50, memoryAddedMb=23),
        'frames': dict(cpuPercent=65, memoryAddedMb=15),
        'brightness': dict(cpuPercent=68, memoryAddedMb=16),
        'edges': dict(cpuPercent=91, memoryAddedMb=16),
        'blur': dict(cpuPercent=84, memoryAddedMb=16),
        'rgba': dict(cpuPercent=134, memoryAddedMb=22),
        'opencv': dict(cpuPercent=153, memoryAddedMb=26),
    },
    # iPhone 17 Pro Max, iOS 27.2.1, 2026-12-05: 00008150-001525200ED2401C-20261205-223353-*.json.
    'iPhone18,2': {
        'none': dict(cpuPercent=47, memoryAddedMb=18, energyMw=29),
        'frames': dict(cpuPercent=48, memoryAddedMb=5, energyMw=30),
        'brightness': dict(cpuPercent=50, memoryAddedMb=9, energyMw=32),
        'edges': dict(cpuPercent=58, memoryAddedMb=5, energyMw=53),
        'blur': dict(cpuPercent=52, memoryAddedMb=5, energyMw=39),
        'rgba': dict(cpuPercent=78, memoryAddedMb=5, energyMw=97),
        'opencv': dict(cpuPercent=78, memoryAddedMb=10, energyMw=73),
    },
}
