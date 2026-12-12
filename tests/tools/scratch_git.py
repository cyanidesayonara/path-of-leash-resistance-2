"""Git commands for throwaway repositories in the tool tests.

A machine with commit.gpgsign set tries to sign every commit, and these
tests then fail or wait on a key. -c overrides that config for the one
command, ahead of the global and system files.
"""

import subprocess


def argv(repo, *args):
    return ["git", "-C", str(repo), "-c", "commit.gpgsign=false", *args]


def run(repo, *args, input=None, env=None):
    return subprocess.run(
        argv(repo, *args), check=True, capture_output=True, text=True, encoding="utf-8", input=input, env=env
    ).stdout
