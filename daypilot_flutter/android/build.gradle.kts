import com.android.build.api.dsl.LibraryExtension
import com.android.build.api.variant.LibraryAndroidComponentsExtension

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

// device_calendar 3.9.0 needs an AGP 8 namespace and compatible compile settings.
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
            extensions.configure<LibraryAndroidComponentsExtension> {
                finalizeDsl { library ->
                    // Java 9+ requires API 30+. Apply after the plugin's own DSL.
                    if ((library.compileSdk ?: 0) < 30) {
                        library.compileSdk = 30
                    }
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
