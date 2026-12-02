import java.io.FileInputStream
import java.util.Properties

plugins { id("com.android.application") }

val ksProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) load(FileInputStream(f))
}

android {
    namespace = "com.altloo.altloo_app"
    compileSdk = 34
    defaultConfig {
        applicationId = "com.altloo.altloo_app"
        minSdk = 24
        targetSdk = 34
        versionCode = 1
        versionName = "1.0"
    }
    signingConfigs {
        create("rel") {
            if (ksProps.getProperty("storeFile") != null) {
                storeFile = file(ksProps.getProperty("storeFile"))
                storePassword = ksProps.getProperty("pass")
                keyAlias = "altloo"
                keyPassword = ksProps.getProperty("pass")
            }
        }
    }
    buildTypes {
        release {
            isMinifyEnabled = false
            signingConfig = if (ksProps.getProperty("storeFile") != null) signingConfigs.getByName("rel") else signingConfigs.getByName("debug")
        }
    }
}
