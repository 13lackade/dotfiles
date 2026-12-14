import heapq
import json
import subprocess


GIB = 1024**3
TRIGGER_SIZE = 128 * GIB
TARGET_SIZE = 96 * GIB


def oldest_removable_paths(path_info, dead_paths, bytes_to_remove):
    candidates = path_info.keys() & dead_paths
    referrer_counts = dict.fromkeys(candidates, 0)
    for path, info in path_info.items():
        for reference in info["references"]:
            if reference != path and reference in candidates:
                referrer_counts[reference] += 1

    # A dependency is eligible once all its referrers have been selected.
    ready = [
        (path_info[path]["registrationTime"], path)
        for path, count in referrer_counts.items()
        if count == 0
    ]
    heapq.heapify(ready)
    selected = []
    selected_bytes = 0
    while ready and selected_bytes < bytes_to_remove:
        _, path = heapq.heappop(ready)
        selected.append(path)
        selected_bytes += path_info[path]["narSize"]
        for reference in path_info[path]["references"]:
            if reference != path and reference in candidates:
                referrer_counts[reference] -= 1
                if referrer_counts[reference] == 0:
                    heapq.heappush(ready, (path_info[reference]["registrationTime"], reference))

    return selected, selected_bytes


def main():
    # A zero GC budget prunes generations without sweeping store paths.
    subprocess.run(
        ["nix-collect-garbage", "--delete-older-than", "7d", "--max-freed", "0"],
        check=True,
    )
    path_info = json.loads(
        subprocess.check_output(
            ["nix", "path-info", "--all", "--json", "--json-format", "1"]
        )
    )
    total_bytes = sum(info["narSize"] for info in path_info.values())
    print(f"Registered Nix store size: {total_bytes / GIB:.1f} GiB", flush=True)
    if total_bytes <= TRIGGER_SIZE:
        return

    dead_paths = set(
        subprocess.check_output(["nix-store", "--gc", "--print-dead"], text=True).splitlines()
    )
    selected, selected_bytes = oldest_removable_paths(
        path_info, dead_paths, total_bytes - TARGET_SIZE
    )
    print(
        f"Selected {len(selected)} paths totaling {selected_bytes / GIB:.1f} GiB "
        f"(goal: {(total_bytes - TARGET_SIZE) / GIB:.1f} GiB)",
        flush=True,
    )
    if selected:
        # Recheck liveness under Nix's GC lock and restrict deletion to this batch.
        subprocess.run(
            ["nix", "store", "delete", "--skip-alive", "--stdin"],
            input="\n".join(selected) + "\n",
            text=True,
            check=True,
        )


if __name__ == "__main__":
    main()
