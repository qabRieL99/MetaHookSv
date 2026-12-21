# Component registry: <path>|<group>|<per-component option>|<injected dep vars>|<default, optional>
# Dependency vars are comma-separated; '-' means the component fetches everything
# itself. (';' cannot be used: it is a CMake list separator even inside quotes.)
# The optional fifth field is the option default: use 0 for components that
# should stay out of the aggregate unless explicitly re-enabled with -D<opt>=ON.
set(METAHOOKSV_COMPONENT_DEFS
    "MetaHook|metahook|METAHOOKSV_BUILD_METAHOOK|FORMAT_VALIDATION_SOURCE_PATH"
    "Plugins/CaptionMod|plugins|METAHOOKSV_BUILD_PLUGIN_CAPTIONMOD|METAHOOK_SOURCE_PATH,FORMAT_VALIDATION_SOURCE_PATH"
    "Plugins/VGUI2Extension|plugins|METAHOOKSV_BUILD_PLUGIN_VGUI2EXTENSION|METAHOOK_SOURCE_PATH,SDL2_INCLUDE_DIRS,SDL3_INCLUDE_DIRS,FORMAT_VALIDATION_SOURCE_PATH"
)
