"""Check every committed snapshot without printing file contents or private paths."""
import subprocess
import sys


# Allow the reviewed example only at this path. A replacement needs a fresh review.
SAMPLE = (b"Examples/Review-Synthetic.csv", b"d1b4882d1d29c8c67f8123c178daa041b8fb638e")
CREDENTIAL = (
    r"-----BEGIN ([A-Z0-9]+ )?PRIVATE KEY-----|"
    r"gh[oprsu]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{40,}|"
    r"AIza[A-Za-z0-9_-]{35}"
)


def git(*args):
    return subprocess.check_output(["git", *args])


def check(commit):
    paths = []
    for entry in git("ls-tree", "-rz", commit).split(b"\0")[:-1]:
        meta, path = entry.split(b"\t", 1)
        if (path, meta.split()[-1]) != SAMPLE:
            paths.append(path)

    # Apply the current checkout's ignore rules even to force-added and deleted files.
    ignored = subprocess.run(
        ["git", "-c", "core.excludesFile=/dev/null", "check-ignore", "--no-index", "--stdin", "-z"],
        input=b"".join(path + b"\0" for path in paths), stdout=subprocess.DEVNULL,
    )
    if ignored.returncode == 0:
        sys.exit(f"{commit[:12]} contains an ignored file. Review local data and signing files.")
    if ignored.returncode != 1:
        sys.exit("Could not check ignored paths.")

    match = subprocess.run(["git", "grep", "--no-textconv", "-aqE", "-e", CREDENTIAL, commit, "--"])
    if match.returncode == 0:
        sys.exit(f"{commit[:12]} contains a possible private key or access token.")
    if match.returncode != 1:
        sys.exit("Could not scan committed contents.")


if __name__ == "__main__":
    if git("rev-parse", "--is-shallow-repository").strip() != b"false":
        sys.exit("Source guard requires the full history of the selected commit.")
    commits = git("rev-list", "HEAD").decode().splitlines()
    for revision in commits:
        check(revision)
    print(f"Source guard passed for {len(commits)} commit(s).")
