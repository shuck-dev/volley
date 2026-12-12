default: check

format:
    find scripts tests -name '*.gd' -not -path 'addons/*' | xargs gdformat

lint:
    find scripts tests -name '*.gd' -not -path 'addons/*' | xargs gdlint

test:
    ./.ci/run_gut.sh

check: format lint test

hooks-install:
    lefthook install
