"""Puts the folder of one character on the path. Every script takes the name of the character first."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
NAME = sys.argv.pop(1) if len(sys.argv) > 1 and os.path.isdir(os.path.join(HERE, "..", sys.argv[1])) else os.environ.get("CHARACTER", "")
assert NAME and NAME != "common", "which character?"
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.normpath(os.path.join(HERE, "..", NAME)))  # its own files win over the common ones
TITLE = NAME.capitalize()
