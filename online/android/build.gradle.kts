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
subprojects {
    project.evaluationDependsOn(":app")
}

// 仅在显式传入 -PskipAndroidLint=true 时跳过 lint 与 lint 模型生成任务。
if (project.findProperty("skipAndroidLint")?.toString() == "true") {
    subprojects {
        tasks.configureEach {
            val n = name
            if (n.startsWith("lint") || n.contains("LintModel")) {
                enabled = false
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
