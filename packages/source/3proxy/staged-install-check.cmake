# The last install rule of 3proxy's CMake project: the source recipe copies
# this file into the source tree and appends `install(SCRIPT ...)` for it.
#
# The recipe installs with `cmake --install --prefix <staged tree>/usr`, so
# every file the install writes must lie in the staged tree, the parent of
# the install prefix. A file anywhere else fails the build, and so does an
# install that recorded no files, which would make this check vacuous.

get_filename_component(_repro_stage "${CMAKE_INSTALL_PREFIX}/.." ABSOLUTE)
list(LENGTH CMAKE_INSTALL_MANIFEST_FILES _repro_count)
if(_repro_count EQUAL 0)
  message(FATAL_ERROR "3proxy: the install recorded no files")
endif()
set(_repro_outside "")
foreach(_repro_file IN LISTS CMAKE_INSTALL_MANIFEST_FILES)
  get_filename_component(_repro_path "${_repro_file}" ABSOLUTE)
  string(FIND "${_repro_path}" "${_repro_stage}/" _repro_at)
  if(NOT _repro_at EQUAL 0)
    list(APPEND _repro_outside "${_repro_path}")
  endif()
endforeach()
if(_repro_outside)
  message(FATAL_ERROR
    "3proxy: installed outside the staged tree ${_repro_stage}: ${_repro_outside}")
endif()
message(STATUS
  "3proxy: all ${_repro_count} installed files are inside ${_repro_stage}")
