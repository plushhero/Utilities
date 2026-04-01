#!/bin/sh

# PROJECT_PATH  - Target project placements
# PROJECT_NAME  - Name of new project
# IDE           - Target IDE. Available: vscode.

if [ -z $1 ]; then 
    PROJECT_PATH=$(pwd)
    PROJECT_NAME="my-new-project"
else 
    if [ -z $2 ]; then
        PROJECT_PATH=$(pwd)/$1
        PROJECT_NAME=$1
    else
        PROJECT_PATH=$1/$2
        PROJECT_NAME=$2
    fi
fi

add_vscode_files(){
    echo "-- Generate vscode files"
    mkdir -p  "${PROJECT_PATH}/.vscode"
    cat <<EOF > "${PROJECT_PATH}/.vscode/launch.json"
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "(gdb) Debug Launch",
            "type": "cppdbg",
            "cwd": "\${workspaceFolder}/build",
            "preLaunchTask": "Compile Debug",
            "MIMode": "gdb",
            "stopAtEntry": false,
            "args": [],
            "environment": [],
            "externalConsole": false,
            "miDebuggerPath": "/usr/bin/gdb",
            "request": "launch",
            "program": "\${workspaceRoot}/build/debug/${PROJECT_NAME}",
            "setupCommands": [
                {
                    "description": "Enable pretty-printing for gdb",
                    "text": "-enable-pretty-printing",
                    "ignoreFailures": true
                },
                {
                    "description": "Set Disassembly Flavor to Intel",
                    "text": "-gdb-set disassembly-flavor intel",
                    "ignoreFailures": true
                }
            ],
        }
    ]
}
EOF

    cat <<EOF > "${PROJECT_PATH}/.vscode/tasks.json"
{
    "version": "2.0.0",
    "tasks": [
        {
            "label": "Compile Debug",
            "command": "\${workspaceFolder}/compile.sh",
            "type": "shell",
            "args": [
                "Debug"
            ],
            "problemMatcher": [
                "\$gcc"
            ],
            "group": {
                "kind": "build",
                "isDefault": true
            }
        }
    ]
}
EOF

    cat <<EOF > "${PROJECT_PATH}/.clang-format"
BasedOnStyle: Google
BreakBeforeBraces: Attach
PointerAlignment: Left
IndentWidth: 4
UseTab: Never
ColumnLimit: 100
EOF

}


case ${IDE} in
    *) add_vscode_files ;;
esac

echo "-- Generate base files"
for d in src lib "include/${PROJECT_NAME}" docs; do
    mkdir -p "${PROJECT_PATH}/${d}"
done    

cat <<EOF > "${PROJECT_PATH}/compile.sh"
#!/bin/sh

cmake -DCMAKE_BUILD_TYPE=\$1 -B build && cd build && make
EOF
chmod +0755 "${PROJECT_PATH}/compile.sh"

cat <<EOF > "${PROJECT_PATH}/docs/readme.md"
# ${PROJECT_NAME}


**Usage**:

\`\`\`shell
    ./compile.sh #[Debug|Release]
    /build/debug/${PROJECT_NAME} || /build/release/${PROJECT_NAME}
\`\`\`
EOF

cat <<EOF > "${PROJECT_PATH}/src/main.cpp"
#include <iostream>

int main(int argc, char const *argv[])
{
    std::cout << "Hello from ${PROJECT_NAME} !" << std::endl;
    return 0;
}
EOF

cat <<EOF > "${PROJECT_PATH}/src/CMakeLists.txt"
file(GLOB_RECURSE SOURCES "*.cpp" "*.c")
file(GLOB_RECURSE HEADERS "*.hpp" "*.h")

set(SOURCES \${SOURCES} \${HEADERS} PARENT_SCOPE)

list(LENGTH SOURCES SOURCES_COUNT)
message(STATUS "Found \${SOURCES_COUNT} source files")

add_executable(\${PROJECT_NAME} \${SOURCES})

target_include_directories(\${PROJECT_NAME}
    PUBLIC
        $<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:include>
    PRIVATE
        \${CMAKE_CURRENT_SOURCE_DIR}/src
)

set_target_output_dirs(\${PROJECT_NAME})
EOF

cat <<EOF > "${PROJECT_PATH}/CMakeLists.txt"
cmake_minimum_required(VERSION 3.19)

project("${PROJECT_NAME}" VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_CXX_FLAGS_COMMON "-Wall -Wextra -pedantic")
set(CMAKE_CXX_FLAGS_DEBUG "\${CMAKE_CXX_FLAGS_DEBUG} -O0 -g -DDEBUG" CACHE STRING "Debug flags" FORCE)
set(CMAKE_CXX_FLAGS_RELEASE "\${CMAKE_CXX_FLAGS_RELEASE} -O3 -g -DNDEBUG" CACHE STRING "Release flags" FORCE)
set(CMAKE_CXX_FLAGS "\${CMAKE_CXX_FLAGS} \${CMAKE_CXX_FLAGS_COMMON}" )

set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS "Debug" "Release" )

function(set_target_output_dirs TARGET_NAME)
    set_target_properties(\${TARGET_NAME} PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY "\${CMAKE_BINARY_DIR}/bin"
        LIBRARY_OUTPUT_DIRECTORY "\${CMAKE_BINARY_DIR}/lib"
        ARCHIVE_OUTPUT_DIRECTORY "\${CMAKE_BINARY_DIR}/lib"
        RUNTIME_OUTPUT_DIRECTORY_DEBUG "\${CMAKE_BINARY_DIR}/debug"
        LIBRARY_OUTPUT_DIRECTORY_DEBUG "\${CMAKE_BINARY_DIR}/debug/lib"
        ARCHIVE_OUTPUT_DIRECTORY_DEBUG "\${CMAKE_BINARY_DIR}/debug/lib"
        RUNTIME_OUTPUT_DIRECTORY_RELEASE "\${CMAKE_BINARY_DIR}/release"
        LIBRARY_OUTPUT_DIRECTORY_RELEASE "\${CMAKE_BINARY_DIR}/release/lib"
        ARCHIVE_OUTPUT_DIRECTORY_RELEASE "\${CMAKE_BINARY_DIR}/release/lib"
    )
endfunction()

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" )
endif()

add_subdirectory(src)

message(STATUS "
****************************************************************
*  Project Configuration Summary                               *
****************************************************************
*  Project name: \${PROJECT_NAME} 
*  Version: \${PROJECT_VERSION}
*  C++ Standard: \${CMAKE_CXX_STANDARD}
*  Build type: \${CMAKE_BUILD_TYPE}
*  Output directory: \${CMAKE_RUNTIME_OUTPUT_DIRECTORY}
****************************************************************
")
EOF

cat <<EOF > "${PROJECT_PATH}/.gitignore"
# IDE
.vscode
.idea
.vs

# Private files
**/__*

# Prerequisites
*.d

# Compiled Object files
*.slo
*.lo
*.o
*.obj

# Precompiled Headers
*.gch
*.pch

# Linker files
*.ilk

# Debugger Files
*.pdb

# Compiled Dynamic libraries
*.so
*.dylib
*.dll
*.so.*


# Fortran module files
*.mod
*.smod

# Compiled Static libraries
*.lai
*.la
*.a
*.lib

# Executables
*.exe
*.out
*.app

# Build directories
build/
Build/
build-*/

# CMake generated files
CMakeFiles/
CMakeCache.txt
cmake_install.cmake
Makefile
install_manifest.txt 
compile_commands.json

# Temporary files
*.tmp 
*.log 
*.bak 
*.swp 

# vcpkg
vcpkg_installed/

# debug information files
*.dwo

# test output & cache
Testing/
.cache/
EOF
