
#!/usr/bin/env bash

set -Eeuo pipefail

# ==========================================
# CONFIGURATION
# ==========================================

REPO_URL="https://github.com/yucode4/test-pull-shark.git"
REPO_DIR="test-pull-shark"

BASE_BRANCH="main"

TOTAL_ITERATIONS=16
DELAY_AFTER_MERGE=60

COMMIT_PREFIX="docs: add changelog update"
PR_PREFIX="Documentation update"

# ==========================================
# CHECK REQUIREMENTS
# ==========================================

echo "Checking requirements..."

for cmd in git gh; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "ERROR: $cmd is not installed."
        exit 1
    fi
done

if ! gh auth status >/dev/null 2>&1; then
    echo "ERROR: GitHub CLI is not authenticated."
    echo "Run: gh auth login"
    exit 1
fi

echo "Requirements verified."

# ==========================================
# CLONE REPOSITORY
# ==========================================

if [ -d "$REPO_DIR" ]; then
    echo "ERROR: Directory '$REPO_DIR' already exists."
    echo "Please remove it or change REPO_DIR."
    exit 1
fi

echo "Cloning repository..."

git clone "$REPO_URL" "$REPO_DIR"

cd "$REPO_DIR"

# Fetch latest changes
git fetch origin

# Checkout main
git checkout "$BASE_BRANCH"
git pull --ff-only origin "$BASE_BRANCH"

# ==========================================
# AUTOMATION LOOP
# ==========================================

for i in $(seq 1 "$TOTAL_ITERATIONS"); do

    echo ""
    echo "=========================================="
    echo "ITERATION $i / $TOTAL_ITERATIONS"
    echo "=========================================="

    # --------------------------------------
    # UPDATE MAIN
    # --------------------------------------

    git checkout "$BASE_BRANCH"
    git pull --ff-only origin "$BASE_BRANCH"

    # --------------------------------------
    # CREATE NEW BRANCH
    # --------------------------------------

    BRANCH="automated/changelog-update-$i"

    echo "Creating branch: $BRANCH"

    git checkout -b "$BRANCH"

    # --------------------------------------
    # UPDATE CHANGELOG
    # --------------------------------------

    echo "Updating CHANGELOG.md..."

    touch CHANGELOG.md

    {
        echo ""
        echo "## Automated Update $i"
        echo ""
        echo "- Added documentation maintenance entry $i."
        echo "- Updated repository changelog."
        echo "- Iteration: $i of $TOTAL_ITERATIONS."
    } >> CHANGELOG.md

    # --------------------------------------
    # COMMIT CHANGES
    # --------------------------------------

    git add CHANGELOG.md

    git commit \
        -m "$COMMIT_PREFIX $i"

    # --------------------------------------
    # PUSH BRANCH
    # --------------------------------------

    echo "Pushing branch..."

    git push -u origin "$BRANCH"

    # --------------------------------------
    # CREATE PULL REQUEST
    # --------------------------------------

    echo "Creating pull request..."

    PR_URL=$(gh pr create \
        --base "$BASE_BRANCH" \
        --head "$BRANCH" \
        --title "$PR_PREFIX $i" \
        --body "## Summary

- Added a unique changelog entry.
- Updated CHANGELOG.md.
- Automated update iteration $i of $TOTAL_ITERATIONS.")

    echo "Pull request created: $PR_URL"

    # --------------------------------------
    # MERGE PULL REQUEST
    # --------------------------------------

    echo "Merging pull request..."

    gh pr merge "$BRANCH" \
        --merge \
        --delete-branch

    echo "Successfully merged iteration $i."

    # --------------------------------------
    # DELAY AFTER MERGE
    # --------------------------------------

    if [ "$i" -lt "$TOTAL_ITERATIONS" ]; then

        echo ""
        echo "Waiting $DELAY_AFTER_MERGE seconds..."
        echo "Next iteration: $((i + 1))"

        sleep "$DELAY_AFTER_MERGE"

    fi

done

# ==========================================
# FINAL CLEANUP
# ==========================================

echo ""
echo "Checking final main branch..."

git checkout "$BASE_BRANCH"
git pull --ff-only origin "$BASE_BRANCH"

# ==========================================
# COMPLETED
# ==========================================

echo ""
echo "=========================================="
echo "AUTOMATION COMPLETED SUCCESSFULLY"
echo "=========================================="

echo "Repository: $REPO_URL"
echo "Total iterations: $TOTAL_ITERATIONS"
echo "Total PRs: $TOTAL_ITERATIONS"
echo "Delay after merge: $DELAY_AFTER_MERGE seconds"
echo "Target branch: $BASE_BRANCH"

echo ""
echo "All updates have been merged into main!"
