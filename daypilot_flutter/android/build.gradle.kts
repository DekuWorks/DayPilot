import com.android.build.api.dsl.LibraryExtension

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// device_calendar 3.9.0 needs an AGP 8 namespace and matching JVM targets.
// Remove this shim after a separately tested calendar-plugin migration.
subprojects {
    if (name == "device_calendar") {
        pluginManager.withPlugin("com.android.library") {
            extensions.configure<LibraryExtension> {
                if (namespace.isNullOrBlank()) {
                    namespace = "com.builttoroam.devicecalendar"
                }
                // The pinned toolchain compiles this plugin's Kotlin for JVM 17.
                compileOptions {
                    sourceCompatibility = JavaVersion.VERSION_17
                    targetCompatibility = JavaVersion.VERSION_17
                }
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
