package hdf.hdf5lib;

import java.io.IOException;

import org.scijava.nativelib.NativeLoader;

/**
 * Loads bundled HDF5 shared libraries from {@code hdf5-native} / {@code hdf5-jni-native} Maven JARs using
 * SciJava native-lib-loader ({@code natives/&lt;platform&gt;/} layout). No Panama/JNI types are referenced
 * here so this class can initialize before jextract-generated classes (FFM) or
 * {@code System.loadLibrary("hdf5_java")} (JNI).
 */
public final class Hdf5NativeLoader {
    /**
     * Skip loading from bundled JARs (use a system install / {@code java.library.path} only). Kept identical
     * to the former {@code NativeLibraryBootstrap} property name for backward compatibility.
     */
    public static final String SKIP_PROPERTY = "hdf.hdf5lib.NativeLibraryBootstrap.skip";

    private static volatile boolean attempted = false;
    private static volatile boolean loaded    = false;

    private Hdf5NativeLoader() {}

    /**
     * Loads natives from bundled JARs when present. Safe to call multiple times.
     *
     * @param includeJniBridge also load {@code hdf5_java} after {@code hdf5} when present (JNI builds)
     */
    public static synchronized void loadBundledNativesIfPresent(boolean includeJniBridge)
    {
        if (attempted)
            return;
        attempted = true;

        if ("true".equalsIgnoreCase(System.getProperty(SKIP_PROPERTY, "")))
            return;

        try {
            NativeLoader.loadLibrary("hdf5");
        }
        catch (IOException e) {
            return;
        }

        if (includeJniBridge) {
            try {
                NativeLoader.loadLibrary("hdf5_java");
            }
            catch (IOException e) {
                return;
            }
        }

        loaded = true;
    }

    /** @return true if bundled libraries were loaded successfully this session */
    public static boolean bundledLoadSucceeded() { return loaded; }
}
