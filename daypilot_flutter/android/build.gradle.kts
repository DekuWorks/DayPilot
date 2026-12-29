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

// device_calendar 3.9.0 predates AGP 8's required library namespace.
// Remove this shim after a separately tested calendar-plugin migration.
subprojects {
    if (name == "device_calendar") {
        pluginManager.withPlugin("com.android.library") {
            extensions.configure<LibraryExtension> {
                if (namespace.isNullOrBlank()) {
                    namespace = "com.builttoroam.devicecalendar"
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
