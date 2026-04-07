#-----------------------------------------------------------------------------
# HDF5JavaNativeBundles.cmake - Package native shared libraries as Maven JARs
#
# Include when HDF5_ENABLE_MAVEN_DEPLOY is ON. Before include, set:
#   HDF5JAVA_MAVEN_NATIVE_JNI - TRUE to add hdf5-jni-native jar (JNI builds only)
#
# Requires: HDF5_MAVEN_PLATFORM, HDF5_MAVEN_ARCHITECTURE, HDF5_JAR_CLASSIFIER,
#           HDF5_PACKAGE_VERSION, HDF5_MAVEN_VERSION_SUFFIX, HDF5_LIBSH_TARGET,
#           HDF5_INSTALL_JAR_DIR, Java_JAR_EXECUTABLE (from FindJava)
# Natives are staged under natives/<platform>/ per SciJava native-lib-loader
# (org.scijava.nativelib.NativeLibraryUtil.Architecture names, lowercased).
#-----------------------------------------------------------------------------

if (NOT DEFINED HDF5JAVA_MAVEN_NATIVE_JNI)
  set (HDF5JAVA_MAVEN_NATIVE_JNI FALSE)
endif ()

if (NOT DEFINED HDF5_MAVEN_PLATFORM OR NOT DEFINED HDF5_MAVEN_ARCHITECTURE)
  message (FATAL_ERROR "HDF5JavaNativeBundles.cmake requires HDF5_MAVEN_PLATFORM and HDF5_MAVEN_ARCHITECTURE")
endif ()

# Map HDF5 Maven classifiers to native-lib-loader platform directory names
if (HDF5_MAVEN_PLATFORM STREQUAL "linux")
  if (HDF5_MAVEN_ARCHITECTURE STREQUAL "aarch64")
    set (HDF5_NATIVE_LOADER_PLATFORM "linux_arm64")
  elseif (HDF5_MAVEN_ARCHITECTURE STREQUAL "x86_64")
    set (HDF5_NATIVE_LOADER_PLATFORM "linux_64")
  elseif (HDF5_MAVEN_ARCHITECTURE STREQUAL "x86")
    set (HDF5_NATIVE_LOADER_PLATFORM "linux_32")
  else ()
    set (HDF5_NATIVE_LOADER_PLATFORM "linux_64")
  endif ()
elseif (HDF5_MAVEN_PLATFORM STREQUAL "windows")
  if (HDF5_MAVEN_ARCHITECTURE STREQUAL "aarch64")
    set (HDF5_NATIVE_LOADER_PLATFORM "windows_arm64")
  else ()
    set (HDF5_NATIVE_LOADER_PLATFORM "windows_64")
  endif ()
elseif (HDF5_MAVEN_PLATFORM STREQUAL "macos")
  if (HDF5_MAVEN_ARCHITECTURE STREQUAL "aarch64")
    set (HDF5_NATIVE_LOADER_PLATFORM "osx_arm64")
  else ()
    set (HDF5_NATIVE_LOADER_PLATFORM "osx_64")
  endif ()
else ()
  message (FATAL_ERROR "HDF5JavaNativeBundles.cmake: unknown HDF5_MAVEN_PLATFORM '${HDF5_MAVEN_PLATFORM}'")
endif ()

string (TIMESTAMP _HDF5JAVA_NATIVE_POM_DATE "%Y-%m-%d %H:%M:%S UTC" UTC)

set (_HDF5_NATIVE_IMPL_VERSION "${HDF5_PACKAGE_VERSION}${HDF5_MAVEN_VERSION_SUFFIX}")

set (_HDF5_NATIVE_MAVEN_JAR
  "${CMAKE_CURRENT_BINARY_DIR}/hdf5-native-${HDF5_PACKAGE_VERSION}${HDF5_MAVEN_VERSION_SUFFIX}-${HDF5_JAR_CLASSIFIER}.jar"
)
set (_HDF5_JNI_NATIVE_MAVEN_JAR
  "${CMAKE_CURRENT_BINARY_DIR}/hdf5-jni-native-${HDF5_PACKAGE_VERSION}${HDF5_MAVEN_VERSION_SUFFIX}-${HDF5_JAR_CLASSIFIER}.jar"
)

set (_HDF5_NATIVE_STAGE "${CMAKE_CURRENT_BINARY_DIR}/native-bundle/hdf5-native")
set (_HDF5_NATIVE_PREFIX "${_HDF5_NATIVE_STAGE}/natives/${HDF5_NATIVE_LOADER_PLATFORM}")

set (_HDF5_JNI_NATIVE_STAGE "${CMAKE_CURRENT_BINARY_DIR}/native-bundle/hdf5-jni-native")
set (_HDF5_JNI_NATIVE_PREFIX "${_HDF5_JNI_NATIVE_STAGE}/natives/${HDF5_NATIVE_LOADER_PLATFORM}")

# Manifest for native bundles (UTF-8, no trailing newline issues)
# Implementation-Version is used by SciJava native-lib-loader for extraction cache keys
set (_HDF5_NATIVE_MANIFEST "${CMAKE_CURRENT_BINARY_DIR}/native-bundle/META-INF_MANIFEST_NATIVE.mf")
file (WRITE ${_HDF5_NATIVE_MANIFEST}
"Manifest-Version: 1.0\nImplementation-Version: ${_HDF5_NATIVE_IMPL_VERSION}\nHDF5-Native-Bundle: hdf5-native\nHDF5-Classifier: ${HDF5_JAR_CLASSIFIER}\nHDF5-Native-Loader-Platform: ${HDF5_NATIVE_LOADER_PLATFORM}\n"
)

set (_HDF5_JNI_NATIVE_MANIFEST "${CMAKE_CURRENT_BINARY_DIR}/native-bundle/META-INF_MANIFEST_JNI_NATIVE.mf")
file (WRITE ${_HDF5_JNI_NATIVE_MANIFEST}
"Manifest-Version: 1.0\nImplementation-Version: ${_HDF5_NATIVE_IMPL_VERSION}\nHDF5-Native-Bundle: hdf5-jni-native\nHDF5-Classifier: ${HDF5_JAR_CLASSIFIER}\nHDF5-Native-Loader-Platform: ${HDF5_NATIVE_LOADER_PLATFORM}\n"
)

if (NOT Java_JAR_EXECUTABLE AND Java_JAVA_EXECUTABLE)
  get_filename_component (_jbin "${Java_JAVA_EXECUTABLE}" DIRECTORY)
  if (EXISTS "${_jbin}/jar${CMAKE_EXECUTABLE_SUFFIX}")
    set (Java_JAR_EXECUTABLE "${_jbin}/jar${CMAKE_EXECUTABLE_SUFFIX}")
  elseif (EXISTS "${_jbin}/jar.exe")
    set (Java_JAR_EXECUTABLE "${_jbin}/jar.exe")
  endif ()
endif ()

if (NOT Java_JAR_EXECUTABLE)
  message (FATAL_ERROR "Java jar tool not found; cannot build hdf5-native Maven bundles.")
endif ()

# Primary native JAR: libhdf5 shared library
add_custom_command (
  OUTPUT ${_HDF5_NATIVE_MAVEN_JAR}
  COMMAND ${CMAKE_COMMAND} -E rm -rf "${_HDF5_NATIVE_STAGE}"
  COMMAND ${CMAKE_COMMAND} -E make_directory "${_HDF5_NATIVE_PREFIX}"
  COMMAND ${CMAKE_COMMAND} -E make_directory "${_HDF5_NATIVE_STAGE}/META-INF"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different "${_HDF5_NATIVE_MANIFEST}" "${_HDF5_NATIVE_STAGE}/META-INF/MANIFEST.MF"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:${HDF5_LIBSH_TARGET}> ${_HDF5_NATIVE_PREFIX}/
  COMMAND ${Java_JAR_EXECUTABLE} cfm ${_HDF5_NATIVE_MAVEN_JAR} ${_HDF5_NATIVE_STAGE}/META-INF/MANIFEST.MF -C ${_HDF5_NATIVE_STAGE} .
  DEPENDS ${HDF5_LIBSH_TARGET}
  COMMENT "Creating Maven native bundle hdf5-native (${HDF5_JAR_CLASSIFIER}, ${HDF5_NATIVE_LOADER_PLATFORM})"
  VERBATIM
)

add_custom_target (hdf5_native_maven_jar ALL DEPENDS ${_HDF5_NATIVE_MAVEN_JAR})
set_target_properties (hdf5_native_maven_jar PROPERTIES FOLDER libraries/java)

install (
  FILES ${_HDF5_NATIVE_MAVEN_JAR}
  DESTINATION ${HDF5_INSTALL_JAR_DIR}
  COMPONENT maven
)

configure_file (
  ${HDF5_SOURCE_DIR}/java/cmake/pom-native.xml.in
  ${CMAKE_CURRENT_BINARY_DIR}/pom-hdf5-native.xml
  @ONLY
)
install (
  FILES ${CMAKE_CURRENT_BINARY_DIR}/pom-hdf5-native.xml
  DESTINATION ${HDF5_INSTALL_JAR_DIR}
  COMPONENT maven
)

# JNI bridge JAR (optional)
if (HDF5JAVA_MAVEN_NATIVE_JNI)
  add_custom_command (
    OUTPUT ${_HDF5_JNI_NATIVE_MAVEN_JAR}
    COMMAND ${CMAKE_COMMAND} -E rm -rf "${_HDF5_JNI_NATIVE_STAGE}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${_HDF5_JNI_NATIVE_PREFIX}"
    COMMAND ${CMAKE_COMMAND} -E make_directory "${_HDF5_JNI_NATIVE_STAGE}/META-INF"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different "${_HDF5_JNI_NATIVE_MANIFEST}" "${_HDF5_JNI_NATIVE_STAGE}/META-INF/MANIFEST.MF"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different $<TARGET_FILE:${HDF5_JAVA_JNI_LIB_TARGET}> ${_HDF5_JNI_NATIVE_PREFIX}/
    COMMAND ${Java_JAR_EXECUTABLE} cfm ${_HDF5_JNI_NATIVE_MAVEN_JAR} ${_HDF5_JNI_NATIVE_STAGE}/META-INF/MANIFEST.MF -C ${_HDF5_JNI_NATIVE_STAGE} .
    DEPENDS ${HDF5_JAVA_JNI_LIB_TARGET}
    COMMENT "Creating Maven native bundle hdf5-jni-native (${HDF5_JAR_CLASSIFIER}, ${HDF5_NATIVE_LOADER_PLATFORM})"
    VERBATIM
  )

  add_custom_target (hdf5_jni_native_maven_jar ALL DEPENDS ${_HDF5_JNI_NATIVE_MAVEN_JAR})
  set_target_properties (hdf5_jni_native_maven_jar PROPERTIES FOLDER libraries/java)

  install (
    FILES ${_HDF5_JNI_NATIVE_MAVEN_JAR}
    DESTINATION ${HDF5_INSTALL_JAR_DIR}
    COMPONENT maven
  )

  configure_file (
    ${HDF5_SOURCE_DIR}/java/cmake/pom-jni-native.xml.in
    ${CMAKE_CURRENT_BINARY_DIR}/pom-hdf5-jni-native.xml
    @ONLY
  )
  install (
    FILES ${CMAKE_CURRENT_BINARY_DIR}/pom-hdf5-jni-native.xml
    DESTINATION ${HDF5_INSTALL_JAR_DIR}
    COMPONENT maven
  )
endif ()
