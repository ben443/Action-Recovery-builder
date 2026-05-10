#!/bin/bash

# Utility to run a test case
# Usage: run_test <test_name> <test_function>
run_test() {
    local name=$1
    local func=$2
    echo "Running test: $name..."
    if $func; then
        echo "✅ $name PASSED"
        return 0
    else
        echo "❌ $name FAILED"
        return 1
    fi
}

# Setup a clean test environment
setup() {
    TEST_DIR=$(mktemp -d)
    cp scripts/convert.sh "$TEST_DIR/"
    cd "$TEST_DIR"
}

# Cleanup test environment
cleanup() {
    cd - > /dev/null
    rm -rf "$TEST_DIR"
}

# Test 1: Missing .repo folder and no second argument
test_missing_repo_no_arg() {
    setup
    touch deps.json
    output=$(bash convert.sh deps.json 2>&1)
    exit_code=$?

    cleanup

    if [ $exit_code -ne 1 ]; then
        echo "Expected exit code 1, but got $exit_code"
        return 1
    fi

    if [[ ! "$output" == *"And .repo folder does not exist"* ]]; then
        echo "Expected error message about missing .repo folder, but got:"
        echo "$output"
        return 1
    fi
    return 0
}

# Test 2: Input file does not exist
test_input_file_missing() {
    setup
    output=$(bash convert.sh non_existent.json 2>&1)
    exit_code=$?

    cleanup

    if [ $exit_code -ne 1 ]; then
        echo "Expected exit code 1, but got $exit_code"
        return 1
    fi

    if [[ ! "$output" == *"does not exist"* ]]; then
        echo "Expected error message about missing input file, but got:"
        echo "$output"
        return 1
    fi
    return 0
}

# Test 3: .repo folder exists (Happy path)
test_repo_exists() {
    setup
    mkdir .repo
    cat <<EOF > deps.json
repository="my-repo"
target_path="my-path"
EOF

    output=$(bash convert.sh deps.json 2>&1)
    exit_code=$?

    if [ $exit_code -ne 0 ]; then
        echo "Expected exit code 0, but got $exit_code"
        echo "Output: $output"
        cleanup
        return 1
    fi

    if [ ! -f .repo/local_manifests/roomservice.xml ]; then
        echo "Expected .repo/local_manifests/roomservice.xml to be created"
        cleanup
        return 1
    fi

    cleanup
    return 0
}

# Test 4: Custom manifest path provided (Happy path)
test_custom_manifest_path() {
    setup
    cat <<EOF > deps.json
repository="my-repo"
target_path="my-path"
EOF

    output=$(bash convert.sh deps.json custom_manifest.xml 2>&1)
    exit_code=$?

    if [ $exit_code -ne 0 ]; then
        echo "Expected exit code 0, but got $exit_code"
        echo "Output: $output"
        cleanup
        return 1
    fi

    if [ ! -f custom_manifest.xml ]; then
        echo "Expected custom_manifest.xml to be created"
        cleanup
        return 1
    fi

    cleanup
    return 0
}

# Run all tests
errors=0
run_test "Missing .repo no arg" test_missing_repo_no_arg || errors=$((errors+1))
run_test "Input file missing" test_input_file_missing || errors=$((errors+1))
run_test "Repo exists" test_repo_exists || errors=$((errors+1))
run_test "Custom manifest path" test_custom_manifest_path || errors=$((errors+1))

if [ $errors -eq 0 ]; then
    echo "All tests passed!"
    exit 0
else
    echo "$errors tests failed."
    exit 1
fi
