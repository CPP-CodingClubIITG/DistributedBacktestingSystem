# External primitives are independently released CMake packages.
# Add find_package(<Package> <version> EXACT CONFIG REQUIRED) with the first consumer.
# Link its exported target only where needed. Configuration must work offline.
