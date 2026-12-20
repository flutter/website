---
title: Continuous delivery with Flutter
description: >
  How to automate continuous building and releasing of your Flutter app.
---

Follow continuous delivery best practices with Flutter to make sure your
application is delivered to your beta testers and validated on a frequent basis
without resorting to manual workflows.

## CI/CD Options

There are a number of continuous integration (CI) and continuous delivery (CD)
options available to help automate the delivery of your application.

### All-in-one options with built-in Flutter functionality

* [Codemagic][]
* [Bitrise][]
* [Appcircle][]

### Integrating fastlane with existing workflows

You can use fastlane with the following tooling:

* [GitHub Actions][]
  * Example: [GitHub Action in Flutter Project][]
* [Cirrus][]
* [Travis][]
* [GitLab][]
* [CircleCI][]
   * [Building and deploying Flutter apps with Fastlane][]

This guide shows how to set up fastlane and then integrate it with
your existing testing and continuous integration (CI) workflows.
For more information, see "Integrating fastlane with existing workflow".

## fastlane

[fastlane][] is an open-source tool suite to automate releases and deployments
for your app.

### Local setup

It's recommended that you test the build and deployment process locally before
migrating to a cloud-based system. You could also choose to perform continuous
delivery from a local machine.

1. Install fastlane `gem install fastlane` or `brew install fastlane`.
Visit the [fastlane docs][fastlane] for more info.
1. Create an environment variable named `FLUTTER_ROOT`,
    and set it to the root directory of your Flutter SDK.
    (This is required for the scripts that deploy for iOS.)
1. Create your Flutter project and set up code signing.
    * ![Android](/assets/images/docs/cd/android.png) Follow the
      [Android app signing steps][].
    * ![iOS](/assets/images/docs/cd/ios.png)
      [Register your app on App Store Connect][register iOS app]
      and [configure signing in Xcode][iOS signing].
1. Check that your project builds.
    * ![Android](/assets/images/docs/cd/android.png)
      Run `flutter build appbundle`.
    * ![iOS](/assets/images/docs/cd/ios.png) Run `flutter build ipa`.
1. Initialize the fastlane projects for each platform.
    * ![Android](/assets/images/docs/cd/android.png) In your `[project]/android`
    directory, run `fastlane init`.
    * ![iOS](/assets/images/docs/cd/ios.png) In your `[project]/ios` directory,
      run `fastlane init` and choose **Manual setup**.
1. Edit the `Appfile`s to ensure they have adequate metadata for your app.
    * ![Android](/assets/images/docs/cd/android.png) Check that `package_name` in
    `[project]/android/fastlane/Appfile` matches your package name in AndroidManifest.xml.
    * ![iOS](/assets/images/docs/cd/ios.png)
      In `[project]/ios/fastlane/Appfile`,
      uncomment `app_identifier` and set it to your app's bundle identifier.
1. Set up your local login credentials for the stores.
    * ![Android](/assets/images/docs/cd/android.png) Follow the [Supply setup steps][]
    and ensure that `fastlane supply init` successfully syncs data from your
    Play Store console. _Treat the .json file like your password and do not check
    it into any public source control repositories._
    * ![iOS](/assets/images/docs/cd/ios.png)
      [Create an App Store Connect API key][App Store Connect API keys]
      with permission to upload builds to TestFlight.
      An individual key inherits its owner's access to apps.
      A team key can access all apps on the team.
      Save the private `.p8` file outside your repository.
      Set the `ASC_KEY_ID` environment variable to the key ID.
      Set `ASC_KEY_PATH` to the file's absolute path.
      For a team key, also set `ASC_ISSUER_ID` to the issuer ID
      shown in App Store Connect.
1. Create a `Fastfile` script for each platform.
    * ![Android](/assets/images/docs/cd/android.png) On Android, follow the
      [fastlane Android beta deployment guide][].
      Your edit could be as simple as adding a `lane` that calls
      `upload_to_play_store`.
      Set the `aab` argument to `../build/app/outputs/bundle/release/app-release.aab`
      to use the app bundle `flutter build` already built.
    * ![iOS](/assets/images/docs/cd/ios.png)
      Add this [TestFlight lane][fastlane iOS beta deployment guide]
      inside the `platform :ios do` block in
      `[project]/ios/fastlane/Fastfile`.
      If the block already defines `beta`, update that lane.
      The lane reuses the archive from `flutter build ipa`.
      Set `skip_submission` to `true` to skip fastlane's distribution step.
      This example [authenticates with a team key][key action].
      For an individual key, omit the `issuer_id` line.

      ```ruby
      lane :beta do
        build_app(
          skip_build_archive: true,
          archive_path: "../build/ios/archive/Runner.xcarchive",
        )
        api_key = app_store_connect_api_key(
          key_id: ENV.fetch("ASC_KEY_ID"),
          issuer_id: ENV.fetch("ASC_ISSUER_ID"),
          key_filepath: ENV.fetch("ASC_KEY_PATH"),
        )
        upload_to_testflight(api_key: api_key, skip_submission: true)
      end
      ```

You're now ready to perform deployments locally or migrate the deployment
process to a continuous integration (CI) system.

### Running deployment locally

1. Build the release mode app.
    * ![Android](/assets/images/docs/cd/android.png) `flutter build appbundle`.
    * ![iOS](/assets/images/docs/cd/ios.png) `flutter build ipa`.
1. Run the Fastfile script on each platform.
    * ![Android](/assets/images/docs/cd/android.png) `cd android` then
    `fastlane [name of the lane you created]`.
    * ![iOS](/assets/images/docs/cd/ios.png) `cd ios` then
    `fastlane [name of the lane you created]`.

### Cloud build and deploy setup

First, follow the local setup section described in 'Local setup' to make sure
the process works before migrating onto a cloud system like Travis.

Store deployment credentials in your CI system's secret store.
Make them available only to trusted deployment jobs.
Don't print credentials in logs or pass them to your app with `--dart-define`.

1. Make login credentials ephemeral.
    * ![Android](/assets/images/docs/cd/android.png) On Android:
        * Remove the `json_key_file` field from `Appfile` and store the string
          content of the JSON in your CI system's encrypted variable.
          Read the environment variable directly in your `Fastfile`.
          ```plaintext
          upload_to_play_store(
            ...
            json_key_data: ENV['<variable name>']
          )
          ```
        * Serialize your upload key (for example, using base64) and save it as
          an encrypted environment variable. You can deserialize it on your CI
          system during the install phase with
          ```bash
          echo "$PLAY_STORE_UPLOAD_KEY" | base64 --decode > [path to your upload keystore]
          ```
    * ![iOS](/assets/images/docs/cd/ios.png) On iOS:
        * Provide the private `.p8` file as a temporary file
          accessible only to the deployment job.
          Set `ASC_KEY_PATH` to its absolute path.
          Set `ASC_KEY_ID` and, for a team key, `ASC_ISSUER_ID`.
          Remove the file when the job ends, even if it fails.
        * Set up signing on the CI runner before running `flutter build ipa`.
          You can use fastlane's [match][Match] to install the distribution
          certificate, its private key, and the provisioning profile.

2. It's recommended to use a Gemfile instead of using an indeterministic
   `gem install fastlane` on the CI system each time to ensure the fastlane
   dependencies are stable and reproducible between local and cloud machines.
   However, this step is optional.
    * In both your `[project]/android` and `[project]/ios` folders, create a
      `Gemfile` containing the following content:
        ```plaintext
        source "https://rubygems.org"

        gem "fastlane"
        ```
    * In both directories, run `bundle update` and check both `Gemfile` and
      `Gemfile.lock` into source control.
    * When running locally, use `bundle exec fastlane` instead of `fastlane`.

3. Create the CI test script such as `.travis.yml` or `.cirrus.yml` in your
   repository root.
    * See [fastlane CI documentation][] for CI specific setup.
    * Shard your script to run on both Linux and macOS platforms.
    * During the setup phase of the CI task, do the following:
         * Ensure Bundler is available using `gem install bundler`.
         * Run `bundle install` in `[project]/android` or `[project]/ios`.
         * Make sure the Flutter SDK is available and set in `PATH`.
         * For Android, ensure the Android SDK is available and the `ANDROID_SDK_ROOT`
           path is set.
         * For iOS, use a macOS runner with a version of Xcode
           [supported by App Store Connect][upload builds].
    * In the script phase of the CI task:
         * Run `flutter build appbundle` for Android or
           `flutter build ipa --build-number=<number>` for iOS.
           For each TestFlight upload,
           replace `<number>` with a [unique build number][iOS build number].
         * `cd android` or `cd ios`
         * `bundle exec fastlane [name of the lane]`

## Xcode Cloud

[Xcode Cloud][] is a continuous integration and delivery service for building,
testing, and distributing apps and frameworks for Apple platforms.

### Requirements

* Xcode 13.4.1 or higher.
* Be enrolled in the [Apple Developer Program][].

### Custom build script

Xcode Cloud recognizes [custom build scripts][] that can be
used to perform additional tasks at a designated time. It also includes a set
of [predefined environment variables][], such as `$CI_WORKSPACE`, which is the
location of your cloned repository.

:::note
The temporary build environment that Xcode Cloud uses includes tools that are
part of macOS and Xcode&mdash;for example, Python&mdash;and additionally Homebrew to
support installing third-party dependencies and tools.
:::

#### Post-clone script

Leverage the post-clone custom build script that runs after
Xcode Cloud clones your Git repository using the following instructions:

Create a file at `ios/ci_scripts/ci_post_clone.sh` and add the content below.

<?code-excerpt "deployment/xcode_cloud/ci_post_clone.sh"?>
```sh
#!/bin/sh

# Fail this script if any subcommand fails.
set -e

# The default execution directory of this script is the ci_scripts directory.
cd $CI_PRIMARY_REPOSITORY_PATH # change working directory to the root of your cloned repo.

# Install Flutter using git.
git clone https://github.com/flutter/flutter.git --depth 1 -b stable $HOME/flutter
export PATH="$PATH:$HOME/flutter/bin"

# Install Flutter artifacts for iOS (--ios), or macOS (--macos) platforms.
flutter precache --ios

# Install Flutter dependencies.
flutter pub get

# Install CocoaPods using Homebrew.
HOMEBREW_NO_AUTO_UPDATE=1 # disable homebrew's automatic updates.
brew install cocoapods

# Install CocoaPods dependencies.
cd ios && pod install # run `pod install` in the `ios` directory.

exit 0
```

This file should be added to your git repository and marked as executable.

```console
$ git add --chmod=+x ios/ci_scripts/ci_post_clone.sh
```

### Workflow configuration

An [Xcode Cloud workflow][] defines the steps performed in the CI/CD process
when your workflow is triggered.

:::note
This requires that your project is already initialized with Git
and linked to a remote repository.
:::

To create a new workflow in Xcode, use the following instructions:

1. Choose **Product > Xcode Cloud > Create Workflow** to open the
   **Create Workflow** sheet.

2. Select the product (app) that the workflow should be attached to, then click
   the **Next** button.

3. The next sheet displays an overview of the default workflow provided by Xcode,
    and can be customized by clicking the **Edit Workflow** button.

#### Branch changes

By default Xcode suggests the Branch Changes condition that starts a new build
for every change to your Git repository's default branch.

For your app's iOS variant, it's reasonable that you would want Xcode Cloud to
trigger your workflow after you've made changes to your flutter packages, or
modified either the Dart or iOS source files within the `lib\` and `ios\`
directories.

This can be achieved by using the following Files and Folders conditions:

![Xcode Workflow Branch Changes](/assets/images/docs/releaseguide/xcode_workflow_branch_changes.png){:width="100%"}

### Next build number

Xcode Cloud defaults the build number for new workflows to `1` and increments
it per successful build. If you're using an existing app with a higher build
number, you'll need to configure Xcode Cloud to use the correct build number
for its builds by simply specifying the `Next Build Number` in your iteration.

Check out [Setting the next build number for Xcode Cloud builds][] for more
information.

[Android app signing steps]: /deployment/android#signing-the-app
[Appcircle]: https://appcircle.io/blog/guide-to-automated-mobile-ci-cd-for-flutter-projects-with-appcircle/
[App Store Connect API keys]:
  {{site.apple-dev}}/help/app-store-connect/get-started/app-store-connect-api/
[register iOS app]: /deployment/ios#register-your-app-on-app-store-connect
[iOS signing]: /deployment/ios#review-xcode-project-settings
[iOS build number]: /deployment/ios#update-the-apps-build-and-version-numbers
[upload builds]:
  {{site.apple-dev}}/help/app-store-connect/manage-builds/upload-builds/
[Bitrise]: https://devcenter.bitrise.io/en/getting-started/quick-start-guides/getting-started-with-flutter-apps
[Cirrus]: https://cirrus-ci.org
[Codemagic]: https://blog.codemagic.io/getting-started-with-codemagic/
[fastlane]: https://docs.fastlane.tools
[fastlane Android beta deployment guide]: https://docs.fastlane.tools/getting-started/android/beta-deployment/
[key action]: https://docs.fastlane.tools/actions/app_store_connect_api_key/
[fastlane CI documentation]: https://docs.fastlane.tools/best-practices/continuous-integration
[fastlane iOS beta deployment guide]: https://docs.fastlane.tools/getting-started/ios/beta-deployment/
[GitHub Action in Flutter Project]: https://github.com/nabilnalakath/flutter-githubaction
[GitHub Actions]: https://github.com/features/actions
[GitLab]: https://docs.gitlab.com/ee/ci/
[CircleCI]: https://circleci.com
[Building and deploying Flutter apps with Fastlane]: https://circleci.com/blog/deploy-flutter-android
[Match]: https://docs.fastlane.tools/actions/match/
[Supply setup steps]: https://docs.fastlane.tools/getting-started/android/setup/#setting-up-supply
[Travis]: https://travis-ci.org/
[Apple Developer Program]: {{site.apple-dev}}/programs
[Xcode Cloud]: {{site.apple-dev}}/xcode-cloud
[Xcode Cloud workflow]: {{site.apple-dev}}/documentation/xcode/xcode-cloud-workflow-reference
[custom build scripts]: {{site.apple-dev}}/documentation/xcode/writing-custom-build-scripts
[predefined environment variables]: {{site.apple-dev}}/documentation/xcode/environment-variable-reference
[Setting the next build number for Xcode Cloud builds]: {{site.apple-dev}}/documentation/xcode/setting-the-next-build-number-for-xcode-cloud-builds#Set-the-next-build-number-to-a-custom-value
