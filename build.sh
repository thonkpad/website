#!/bin/sh
set -e
cd "$(dirname "$0")"
rm -rf public
emacs -Q --script build-site.el
