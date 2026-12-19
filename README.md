# Sing Khmer · ក្តារចុចខ្មែរសម្រាប់ Mac

**`nh srolanh bong` → ខ្ញុំស្រឡាញ់បង**

Type Khmer with Latin letters in your Mac apps. Sing Khmer runs offline as a native macOS input method. Tap **fn / Globe 🌐** to switch between Sing Khmer and your usual keyboard.

[Watch the 29-second setup and typing guide](docs/keyboard.mp4) · [ភាសាខ្មែរ](#khmer) · [Hand-curated vocabulary](Resources/Vocabulary.json)

[![Swift keyboard demo showing nh, srolanh and bong becoming ខ្ញុំស្រឡាញ់បង](docs/typing.gif)](docs/keyboard.mp4)

The demo shows the Swift engine’s suggestions in an illustrated typing window. The candidate panel in your apps may look different.

## Install locally

You need a Mac with Swift 5.9 or newer. The package targets macOS 11 and later. If you don't have the Xcode Command Line Tools, run `xcode-select --install` in Terminal and finish the installer first.

1. Download and unzip the project. In Finder, right-click the folder containing `Package.swift` and choose **New Terminal at Folder**.
2. Run the command below. It compiles and signs the keyboard locally, then installs it at `~/Library/Input Methods/SingKhmer.app`. Running it again replaces the installed copy and keeps your personal words.

   ```bash
   ./build.sh install
   ```

3. **Log out of your Mac and sign back in** after the first install.
4. Open **System Settings → Keyboard → Text Input → Edit**. Click **+**, search for **Khmer**, select **Sing Khmer** and click **Add**. Keep your usual keyboard enabled too.

On older macOS versions, find the list under **System Preferences → Keyboard → Input Sources**.

## Switch with fn / Globe 🌐

In **System Settings → Keyboard**, set **Press 🌐 key to** or **Press fn key to** to **Change Input Source**. Tap the key until **Sing Khmer** appears. Tap again to cycle to another keyboard. With two input sources, one tap switches back.

If the key opens emoji, check that setting again. You can also use the Input menu in the menu bar or **Control–Space** to return to the last input source. See [Apple’s input source guide](https://support.apple.com/en-gb/guide/mac-help/-mchlp1406/mac).

## Try your first sentence

Open TextEdit, select Sing Khmer and type **`nh` → Space → `srolanh` → Space → `bong` → 1**. You should see **ខ្ញុំស្រឡាញ់បង** with the default dictionary. The final **1** picks the first suggestion immediately, even when a word could start a longer phrase.

| Key | While typing |
|---|---|
| Space | Accept the highlighted word. Press twice for a visible space between Khmer words. |
| 1–9 | Pick a numbered suggestion. |
| Arrow keys or Tab | Move through the choices. |
| Return | Keep your Latin spelling. |
| Esc | Cancel the current word. |
| Delete | Edit the spelling. Immediately after conversion, undo it in apps that support reading the previous text. |

## Words and privacy

The [hand-curated list](Resources/Vocabulary.json) contains **1,244 Khmer words and phrases** with **1,476 distinct Latin spellings**. For example, `nh`, `knh`, `nhom` and `nhum` all map to ខ្ញុំ. The [suggestion dictionary](Resources/Suggestions.json) adds guesses for 4,938 more Khmer words and recognizes common English words.

Choose **Add Word…** from the Sing Khmer input menu to teach it a spelling. **Edit My Words…** opens your own list. Choices, personal words and missed spellings stay on your Mac in `~/Library/Application Support/SingKhmer/`. Keep this folder private.

## Update or uninstall

Switch to another keyboard before updating. Run `./build.sh install` from the updated folder, then switch back to Sing Khmer. If it does not appear, log out and back in and check your input sources.

To uninstall, remove Sing Khmer from the input source list with **−**, then run `./build.sh uninstall`. Your personal words and history stay on your Mac.

<a id="khmer"></a>
## ភាសាខ្មែរ

Sing Khmer ជាក្តារចុចសម្រាប់ Mac ដែលអាចបម្លែងអក្សរឡាតាំងទៅជាអក្សរខ្មែរដោយមិនចាំបាច់ភ្ជាប់អ៊ីនធឺណិត។

1. ដំឡើង Xcode Command Line Tools ដោយវាយ `xcode-select --install` ក្នុង Terminal បើមិនទាន់មាន។
2. បើក Terminal នៅក្នុងថតគម្រោង រួចវាយ `./build.sh install`។ ពេលដំឡើងលើកដំបូង សូមចាកចេញពីគណនី Mac រួចចូលវិញ។
3. បើក **System Settings → Keyboard → Text Input → Edit → +**។ ស្វែងរក **Khmer** ជ្រើស **Sing Khmer** រួចចុច **Add**។
4. នៅក្នុង **Keyboard** កំណត់ **Press 🌐 key to** ឬ **Press fn key to** ជា **Change Input Source**។ ចុច **fn / 🌐** ដើម្បីប្តូរក្តារចុច។
5. បើក TextEdit រួចវាយ `nh` ចុច **Space** វាយ `srolanh` ចុច **Space** ហើយវាយ `bong` ចុច **1**។ អ្នកនឹងឃើញ **ខ្ញុំស្រឡាញ់បង**។

[មើលវីដេអូណែនាំ](docs/keyboard.mp4) · [បញ្ជីពាក្យដែលក្រុមការងារបានពិនិត្យដោយផ្ទាល់](Resources/Vocabulary.json)

## Development

Open [Package.swift](Package.swift) in Xcode or run `./build.sh` to build without installing. Run `./build.sh test` with XCTest available. The suite checks typing, learning and 41,551 reference inputs. The compressed reference file in `Fixtures/` is only used by tests.

The Swift engine reads `Resources/Vocabulary.json` directly. Each entry has a unique Khmer word, a frequency from 1 to 5 and an array of spellings. Write multiword spellings with a space. Rebuild after editing. The fallback suggestions are precomputed, so changing a spelling updates direct matches only. Review any changes to the reference results before accepting a dictionary edit.

## License

Original code and hand-curated entries use the [MIT license](LICENSE). Keep the [third-party notices](THIRD_PARTY.md) and [dictionary licenses](Resources/licenses/) with redistributed copies.
