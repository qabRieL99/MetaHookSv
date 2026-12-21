# MetaHookSv aggregator
#
# This repository aggregates the MetaHookSv components, each of which lives in
# its own git submodule and is a self-contained CMake project:
#
#   MetaHook/          core launcher / SDK host
#   Plugins/CaptionMod, Plugins/VGUI2Extension
#
# Every enabled component is added to this single CMake tree with
# add_subdirectory(), so one configure produces one solution holding the real
# component targets. Components therefore stay includable as subprojects:
#   - shared vendor targets are added only when no sibling component has
#     added them yet (`if(NOT TARGET ...)`);
#   - imported targets stay directory-scoped (no GLOBAL);
#   - per-component trees such as the synchronized gamedata are anchored to
#     PROJECT_BINARY_DIR, not CMAKE_BINARY_DIR;
#   - generic cache variables (for example BUILD_SHARED_LIBS) are not forced.
#
# Usage (MSVC x86 / Win32 is required by every component). Configure one build
# tree per configuration under build/<arch>/<config> so the default install
# prefix can carry the same arch/config (see the layout block below):
#   cmake -S . -B build/x86/Release -A Win32
#   cmake --build build/x86/Release --config Release
#   cmake --install build/x86/Release --config Release   # stages into install/x86/Release
#
# The aggregated sibling sources are injected per component (see the registry
# below) so components consume the local submodules instead of downloading
# their own copies.

cmake_minimum_required(VERSION 3.21)

include(cmake/Components.cmake)
option(FORMAT_VALIDATION_ONLY "Configure only clang-format targets without native dependencies" OFF)
if(FORMAT_VALIDATION_ONLY)
    project(MetaHookSvFormatValidation LANGUAGES NONE)
    include(cmake/FormatValidation.cmake)
    return()
endif()

project(MetaHookSv LANGUAGES C CXX RC)

# Allow components to group their targets into IDE solution folders via the
# target FOLDER property (a no-op unless the USE_FOLDERS global property is on).
set_property(GLOBAL PROPERTY USE_FOLDERS ON)

if(NOT WIN32 OR NOT MSVC OR NOT CMAKE_SIZEOF_VOID_P EQUAL 4)
    message(FATAL_ERROR "MetaHookSv components require Windows MSVC x86. Configure with -A Win32.")
endif()

# ---------------------------------------------------------------------------
# Options
# ---------------------------------------------------------------------------
option(METAHOOKSV_INIT_SUBMODULES "Run 'git submodule update --init --recursive' at configure time" ON)

# ---------------------------------------------------------------------------
# Shared build/install layout: build/<arch>/<config> and install/<arch>/<config>.
#
# Configure one CMake tree per configuration (for example -B build/x86/Release),
# so the configuration is already known at configure time. That is required:
# a multi-config generator cannot expand $<CONFIG> inside CMAKE_INSTALL_PREFIX,
# because the generated cmake_install.cmake runs with CMAKE_INSTALL_PREFIX
# already defined and would install into a literal "$<CONFIG>" directory.
# ---------------------------------------------------------------------------
if(CMAKE_SIZEOF_VOID_P EQUAL 4)
    set(METAHOOKSV_BUILD_ARCH "x86")
elseif(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(METAHOOKSV_BUILD_ARCH "x64")
else()
    message(FATAL_ERROR "Unsupported pointer size ${CMAKE_SIZEOF_VOID_P}; expected 4 (x86) or 8 (x64).")
endif()

# Derive the configuration from the build tree leaf (build/x86/<config>); fall
# back to CMAKE_BUILD_TYPE for single-config generators, then to Release.
get_filename_component(_metahooksv_build_leaf "${CMAKE_BINARY_DIR}" NAME)
if(_metahooksv_build_leaf MATCHES "^(Debug|Release)$")
    set(METAHOOKSV_BUILD_CONFIG "${_metahooksv_build_leaf}")
elseif(CMAKE_BUILD_TYPE MATCHES "^(Debug|Release)$")
    set(METAHOOKSV_BUILD_CONFIG "${CMAKE_BUILD_TYPE}")
else()
    set(METAHOOKSV_BUILD_CONFIG "Release")
endif()
unset(_metahooksv_build_leaf)

# Stage every component into one shared prefix unless one was chosen explicitly.
if(CMAKE_INSTALL_PREFIX_INITIALIZED_TO_DEFAULT)
    set(CMAKE_INSTALL_PREFIX "${CMAKE_SOURCE_DIR}/install/${METAHOOKSV_BUILD_ARCH}/${METAHOOKSV_BUILD_CONFIG}"
        CACHE PATH "Shared install prefix for all components" FORCE)
elseif(DEFINED CACHE{METAHOOKSV_INSTALL_PREFIX})
    # Build trees from the former ExternalProject superbuild kept the shared
    # prefix in METAHOOKSV_INSTALL_PREFIX; carry it over once.
    set(CMAKE_INSTALL_PREFIX "${METAHOOKSV_INSTALL_PREFIX}" CACHE PATH "Shared install prefix for all components" FORCE)
    unset(METAHOOKSV_INSTALL_PREFIX CACHE)
endif()

# Group master switches; a component builds only when both its group and its own
# option are ON.
option(METAHOOKSV_BUILD_METAHOOK "Build the MetaHook core component" ON)
option(METAHOOKSV_BUILD_PLUGINS "Build the Plugins/* components" ON)

# The compiler-free format entry point uses the same component registry.

# Register a per-component option (default ON) for every entry.
foreach(_def IN LISTS METAHOOKSV_COMPONENT_DEFS)
    string(REPLACE "|" ";" _fields "${_def}")
    list(GET _fields 0 _path)
    list(GET _fields 2 _opt)
    # The optional fifth field overrides the default (e.g. 0 keeps the component
    # out of the aggregate unless explicitly enabled from the cache/command line).
    list(LENGTH _fields _field_count)
    if(_field_count GREATER 4)
        list(GET _fields 4 _default)
    else()
        set(_default ON)
    endif()
    option(${_opt} "Build ${_path}" ${_default})
endforeach()

# ---------------------------------------------------------------------------
# Submodules
# ---------------------------------------------------------------------------
if(METAHOOKSV_INIT_SUBMODULES)
    find_package(Git REQUIRED)
    message(STATUS "Initializing submodules (recursive)...")
    execute_process(
        COMMAND "${GIT_EXECUTABLE}" -C "${CMAKE_CURRENT_SOURCE_DIR}" submodule update --init --recursive
        RESULT_VARIABLE _submodule_result)
    if(NOT _submodule_result EQUAL 0)
        message(FATAL_ERROR "git submodule update --init --recursive failed (${_submodule_result}).")
    endif()
endif()

# Formatting uses the shared submodule and does not depend on native build options.
include(cmake/FormatValidation.cmake)

# ---------------------------------------------------------------------------
# Dependency injection: map a component's external dependency variable to the
# aggregated sibling submodule path.
# ---------------------------------------------------------------------------
function(metahooksv_dependency_path dep_var out_var)
    if(dep_var STREQUAL "FORMAT_VALIDATION_SOURCE_PATH")
        set(_path "${FORMAT_VALIDATION_SOURCE_PATH}")
    elseif(dep_var STREQUAL "METAHOOK_SOURCE_PATH")
        set(_path "${CMAKE_CURRENT_SOURCE_DIR}/MetaHook")
    elseif(dep_var STREQUAL "SDL2_INCLUDE_DIRS")
        # SDL consumers read the public headers straight from MetaHook's SDL
        # submodules; they exist at configure time, unlike the installed copies.
        set(_path "${CMAKE_CURRENT_SOURCE_DIR}/MetaHook/thirdparty/sdl2-compat/include")
    elseif(dep_var STREQUAL "SDL3_INCLUDE_DIRS")
        set(_path "${CMAKE_CURRENT_SOURCE_DIR}/MetaHook/thirdparty/SDL3/include")
    else()
        message(FATAL_ERROR "Unknown injected dependency variable: ${dep_var}")
    endif()
    set(${out_var} "${_path}" PARENT_SCOPE)
endfunction()

include(cmake/TargetFolders.cmake)

# Add one component from its own function scope: the injected dependency
# variables are normal variables of this call, so they reach only that
# component's directory and shadow its cache defaults (CMP0126). Locals are
# '_'-prefixed because the component's directory inherits this scope too.
function(metahooksv_add_component _component_path _component_deps
        _component_group_folder _component_folder _component_recursive)
    if(NOT _component_deps STREQUAL "-")
        string(REPLACE "," ";" _dep_list "${_component_deps}")
        foreach(_dep IN LISTS _dep_list)
            metahooksv_dependency_path("${_dep}" _dep_path)
            if(NOT IS_DIRECTORY "${_dep_path}")
                message(FATAL_ERROR "${_component_path} requires ${_dep} at ${_dep_path}, which is missing. "
                    "Initialize submodules (METAHOOKSV_INIT_SUBMODULES=ON) or update them.")
            endif()
            set(${_dep} "${_dep_path}")
        endforeach()
    endif()
    set(_component_source_dir "${CMAKE_CURRENT_SOURCE_DIR}/${_component_path}")
    add_subdirectory("${_component_source_dir}"
        "${CMAKE_CURRENT_BINARY_DIR}/${_component_path}")

    # Group a component's own targets into one IDE filter. A component may add
    # subdirectories of its own (tests, ...); those targets belong to the same
    # component. Vendored libraries keep the folder their component assigned
    # them, so an existing FOLDER is left as is -- except when it merely repeats
    # the group root, which is moved to the component's subfilter.
    if(NOT _component_folder STREQUAL "-")
        if(_component_recursive)
            metahooksv_collect_component_targets("${_component_source_dir}"
                _component_targets)
        else()
            get_property(_component_targets DIRECTORY "${_component_source_dir}"
                PROPERTY BUILDSYSTEM_TARGETS)
        endif()
        metahooksv_assign_component_folders("${_component_targets}"
            "${_component_group_folder}" "${_component_folder}")
    endif()
endfunction()

# ---------------------------------------------------------------------------
# Build configuration shared by every component.
# ---------------------------------------------------------------------------
get_property(_is_multi_config GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(_is_multi_config)
    set(CMAKE_CONFIGURATION_TYPES "Debug;Release" CACHE STRING "Supported configurations" FORCE)
else()
    if(NOT CMAKE_BUILD_TYPE)
        set(CMAKE_BUILD_TYPE Release CACHE STRING "Configuration for single-config generators" FORCE)
    endif()
    if(NOT CMAKE_BUILD_TYPE MATCHES "^(Debug|Release)$")
        message(FATAL_ERROR "Select Debug or Release (got CMAKE_BUILD_TYPE='${CMAKE_BUILD_TYPE}').")
    endif()
endif()

# Component tests (opt-in per component) are reachable from this tree's CTest.
enable_testing()

# ---------------------------------------------------------------------------
# Add every enabled component.
# ---------------------------------------------------------------------------
set(_targets_metahook)
set(_targets_plugins)

foreach(_def IN LISTS METAHOOKSV_COMPONENT_DEFS)
    string(REPLACE "|" ";" _fields "${_def}")
    list(GET _fields 0 _path)
    list(GET _fields 1 _group)
    list(GET _fields 2 _opt)
    list(GET _fields 3 _dep_vars)

    # Group master switch.
    if(_group STREQUAL "metahook")
        set(_group_enabled ${METAHOOKSV_BUILD_METAHOOK})
    elseif(_group STREQUAL "plugins")
        set(_group_enabled ${METAHOOKSV_BUILD_PLUGINS})
    else()
        set(_group_enabled ON)
    endif()

    if(NOT _group_enabled OR NOT ${_opt})
        message(STATUS "Skipping ${_path} (disabled)")
        continue()
    endif()

    if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_path}/CMakeLists.txt")
        message(FATAL_ERROR "${_path} has no CMakeLists.txt at ${CMAKE_CURRENT_SOURCE_DIR}/${_path}. "
            "Initialize submodules (METAHOOKSV_INIT_SUBMODULES=ON) or update them.")
    endif()

    # Each component's primary target is named after its directory.
    get_filename_component(_name "${_path}" NAME)
    message(STATUS "Enabling ${_path} (target '${_name}')")
    # Each group maps to one IDE filter. Plugins and PluginLibs add a
    # per-component subfilter so their targets and tests are grouped by
    # component instead of piling up at the group root.
    if(_group STREQUAL "metahook")
        set(_component_group_folder "MetaHookCore")
        set(_component_folder "MetaHookCore")
        set(_component_recursive FALSE)
    elseif(_group STREQUAL "plugins")
        set(_component_group_folder "MetaHookPlugins")
        set(_component_folder "MetaHookPlugins/${_name}")
        set(_component_recursive TRUE)
    else()
        set(_component_group_folder "-")
        set(_component_folder "-")
        set(_component_recursive FALSE)
    endif()
    metahooksv_add_component("${_path}" "${_dep_vars}"
        "${_component_group_folder}" "${_component_folder}" "${_component_recursive}")
    if(NOT TARGET ${_name})
        message(FATAL_ERROR "${_path} did not define its primary target '${_name}'.")
    endif()

    # Plugin lists and runtime library lookups use the same names in both configs.
    # In particular, do not inherit Bullet's cached CMAKE_DEBUG_POSTFIX (_Debug).
    if(_group STREQUAL "plugins")
        set_target_properties(${_name} PROPERTIES DEBUG_POSTFIX "")
    endif()

    list(APPEND _targets_${_group} ${_name})
endforeach()

# ---------------------------------------------------------------------------
# Group convenience targets. MetaHook needs none: its own target is `MetaHook`,
# and a `metahook` group target would differ from it only by case, which
# Windows file names and Visual Studio project names cannot tell apart.
# ---------------------------------------------------------------------------
install(DIRECTORY assets/ DESTINATION .)

add_custom_target(all-components)
add_dependencies(all-components ${_targets_metahook})
if(_targets_plugins)
    add_custom_target(plugins)
    add_dependencies(plugins ${_targets_plugins})
    add_dependencies(all-components plugins)
endif()
# MetaHook's blob companion is not a component primary target, so add it here.
if(TARGET MetaHook_blob)
    add_dependencies(all-components MetaHook_blob)
endif()

message(STATUS "MetaHookSv aggregator configured.")
message(STATUS "  Components: metahook=${_targets_metahook} plugins=${_targets_plugins}")
message(STATUS "  Layout: ${METAHOOKSV_BUILD_ARCH}/${METAHOOKSV_BUILD_CONFIG}")
message(STATUS "  Install prefix: ${CMAKE_INSTALL_PREFIX}")
