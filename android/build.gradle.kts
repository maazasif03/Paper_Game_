allprojects {
    repositories {
        google()
        mavenCentral()
    }
    tasks.withType<Delete>().configureEach {
        doFirst {
            try {
                targetFiles.files.forEach { target ->
                    if (target.exists()) {
                        target.walkBottomUp().forEach { f ->
                            try {
                                java.nio.file.Files.setAttribute(f.toPath(), "dos:readonly", false)
                            } catch (_: Exception) {}
                            f.setWritable(true)
                            try {
                                java.nio.file.Files.deleteIfExists(f.toPath())
                            } catch (_: Exception) {}
                        }
                    }
                }
            } catch (_: Exception) {}
        }
    }
    tasks.matching { it.name.contains("NativeLibs") || it.name.contains("Assets") }.configureEach {
        doFirst {
            try {
                outputs.files.files.forEach { target ->
                    if (target.exists()) {
                        target.walkBottomUp().forEach { f ->
                            try {
                                java.nio.file.Files.setAttribute(f.toPath(), "dos:readonly", false)
                            } catch (_: Exception) {}
                            f.setWritable(true)
                        }
                    }
                }
            } catch (_: Exception) {}
        }
    }
}

val externalBuildDir = file("D:/FlutterBuilds/StonePaper")
if (!externalBuildDir.exists()) {
    externalBuildDir.mkdirs()
}
rootProject.layout.buildDirectory.set(externalBuildDir)

subprojects {
    val newSubprojectBuildDir = externalBuildDir.resolve(project.name)
    project.layout.buildDirectory.set(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
    delete(rootProject.file("../build"))
}

