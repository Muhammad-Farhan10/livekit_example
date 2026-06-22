allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url = uri("https://maven.livekit.io/releases") }
        maven { url = uri("https://jitpack.io") }  // Required for some LiveKit deps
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
subprojects {
    project.evaluationDependsOn(":app")

    // Make nosmai-release.aar available to ALL subprojects (notably :nosmai_camera_sdk,
    // which references it by flatDir name coordinate ':nosmai-release:').
    repositories {
        flatDir {
            dirs("${rootProject.projectDir}/libs")
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
