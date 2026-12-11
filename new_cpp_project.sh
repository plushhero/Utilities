
    
  
#!/bin/sh
# Usage: new_cpp_project.sh [name] | [parent-directory name]
set -eu

case $# in
    0) PROJECT_NAME=my-new-project; PROJECT_PATH="$(pwd)/$PROJECT_NAME" ;;
    1) PROJECT_NAME=$1; PROJECT_PATH="$(pwd)/$PROJECT_NAME" ;;
    2) PROJECT_NAME=$2; PROJECT_PATH="$1/$PROJECT_NAME" ;;
    *) printf 'Usage: %s [name] | [parent-directory name]\n' "$0" >&2; exit 2 ;;
esac
case "$PROJECT_NAME" in
    ''|[!a-zA-Z_]*|*[!a-zA-Z0-9_-]*|all|clean|help|install|test|package|edit_cache|rebuild_cache|ZERO_CHECK|ALL_BUILD|RUN_TESTS)
        printf 'Invalid or reserved CMake project name: %s\n' "$PROJECT_NAME" >&2; exit 2 ;;
esac
# Resolve relative paths before creating anything; never overwrite a project.
case "$PROJECT_PATH" in /*) ;; *) PROJECT_PATH="$(pwd)/$PROJECT_PATH" ;; esac
if [ -e "$PROJECT_PATH" ] || [ -L "$PROJECT_PATH" ]; then
    printf 'Destination already exists: %s\n' "$PROJECT_PATH" >&2; exit 1
fi
mkdir -p "$(dirname "$PROJECT_PATH")"
mkdir "$PROJECT_PATH"
mkdir -p "$PROJECT_PATH/src" "$PROJECT_PATH/lib" "$PROJECT_PATH/include/$PROJECT_NAME" "$PROJECT_PATH/docs" "$PROJECT_PATH/.vscode"
cd "$PROJECT_PATH"

cat > CMakeLists.txt <<EOF
cmake_minimum_required(VERSION 3.19)
project(${PROJECT_NAME} VERSION 0.1.0 LANGUAGES C CXX)
EOF
cat >> CMakeLists.txt <<'EOF'
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE Debug CACHE STRING "Build type" FORCE)
endif()
set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS Debug Release RelWithDebInfo MinSizeRel)
add_subdirectory(src)
EOF
cat > src/CMakeLists.txt <<'EOF'
file(GLOB_RECURSE SOURCES CONFIGURE_DEPENDS "*.cpp" "*.cc" "*.cxx" "*.c")
add_executable(${PROJECT_NAME} ${SOURCES})
target_include_directories(${PROJECT_NAME} PRIVATE
    "${PROJECT_SOURCE_DIR}/include"
    "${CMAKE_CURRENT_SOURCE_DIR}"
)
if(MSVC)
    target_compile_options(${PROJECT_NAME} PRIVATE /W4)
elseif(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang" AND CMAKE_C_COMPILER_ID MATCHES "GNU|Clang")
    target_compile_options(${PROJECT_NAME} PRIVATE -Wall -Wextra -Wpedantic)
endif()
target_compile_definitions(${PROJECT_NAME} PRIVATE $<$<CONFIG:Debug>:DEBUG>)
set_target_properties(${PROJECT_NAME} PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY_DEBUG "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY_RELEASE "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY_RELWITHDEBINFO "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY_MINSIZEREL "${CMAKE_BINARY_DIR}/bin"
)
EOF
cat > src/main.cpp <<EOF
#include <iostream>

int main() {
    std::cout << "Hello from ${PROJECT_NAME}!" << std::endl;
    return 0;
}
EOF
cat > compile.sh <<'EOF'
#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
case ${1:-Debug} in
    Debug|debug) TYPE=Debug; DIR=debug ;;
    Release|release) TYPE=Release; DIR=release ;;
    RelWithDebInfo|relwithdebinfo) TYPE=RelWithDebInfo; DIR=relwithdebinfo ;;
    MinSizeRel|minsizerel) TYPE=MinSizeRel; DIR=minsizerel ;;
    *) printf 'Usage: %s [Debug|Release|RelWithDebInfo|MinSizeRel]\n' "$0" >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ]; then exit 2; fi
command -v cmake >/dev/null 2>&1 || { echo 'CMake is required' >&2; exit 1; }
cmake -S "$ROOT" -B "$ROOT/build/$DIR" -DCMAKE_BUILD_TYPE="$TYPE"
cmake --build "$ROOT/build/$DIR" --config "$TYPE" --parallel
EOF
chmod +x compile.sh
cat > .vscode/launch.json <<EOF
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "(gdb) Debug Launch",
            "type": "cppdbg",
            "request": "launch",
            "program": "\${workspaceFolder}/build/debug/bin/${PROJECT_NAME}",
            "cwd": "\${workspaceFolder}",
            "preLaunchTask": "Compile Debug",
            "MIMode": "gdb",
            "stopAtEntry": false,
            "args": [],
            "externalConsole": false,
            "setupCommands": [{"text": "-enable-pretty-printing", "ignoreFailures": true}]
        }
    ]
}
EOF
cat > .vscode/tasks.json <<'EOF'
{
    "version": "2.0.0",
    "tasks": [
        {
            "label": "Compile Debug",
            "type": "process",
            "command": "${workspaceFolder}/compile.sh",
            "args": ["Debug"],
            "problemMatcher": ["$gcc"],
            "group": {"kind": "build", "isDefault": true}
        },
        {
            "label": "Compile Release",
            "type": "process",
            "command": "${workspaceFolder}/compile.sh",
            "args": ["Release"],
            "problemMatcher": ["$gcc"],
            "group": "build"
        }
    ]
}
EOF
cat > .vscode/c_cpp_properties.json <<'EOF'
{
    "version": 4,
    "configurations": [{
        "name": "Linux",
        "includePath": ["${workspaceFolder}/include", "${workspaceFolder}/src"],
        "compileCommands": "${workspaceFolder}/build/debug/compile_commands.json",
        "cppStandard": "c++17"
    }]
}
EOF
cat > .clang-format <<'EOF'
BasedOnStyle: Google
BreakBeforeBraces: Attach
PointerAlignment: Left
IndentWidth: 4
UseTab: Never
ColumnLimit: 100
EOF
cat > .gitignore <<'EOF'
/build/
/build-*/
/Build/
CMakeFiles/
CMakeCache.txt
cmake_install.cmake
compile_commands.json
Testing/
.cache/
.idea/
.vs/
*.o
*.obj
*.so
*.so.*
*.a
*.dll
*.dylib
*.exe
*.pdb
*.tmp
*.log
*.swp
vcpkg_installed/
EOF
cat > docs/readme.md <<EOF
# ${PROJECT_NAME}

Requirements: CMake 3.19+, C/C++ compilers with C++17 support, and a CMake build tool (Make or Ninja). For VS Code debugging, install the Microsoft C/C++ extension and GDB.

Run from the project root:

\`\`\`sh
./compile.sh Debug
./build/debug/bin/${PROJECT_NAME}
./compile.sh Release
./build/release/bin/${PROJECT_NAME}
\`\`\`
EOF
# Preserve empty directories when committed to Git.
touch lib/.gitkeep "include/$PROJECT_NAME/.gitkeep"
printf 'Project created: %s\n' "$PROJECT_PATH"
