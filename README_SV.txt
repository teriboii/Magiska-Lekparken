MAGISKA LEKPARKEN – ANDROID APK-PROJEKT

Detta är ett Android Studio/Gradle-projekt som paketerar spelets HTML i en helskärms-WebView-app för Android, liggande läge.

VIKTIGT:
- Den här ZIP-filen är källprojektet, inte själva APK-filen.
- Spelet hämtar Three.js från ett CDN och behöver därför internet för att ladda 3D-motorn.
- För att bygga APK lokalt krävs Android SDK och Java 17.

ENKEL VÄG VIA GITHUB ACTIONS:
1. Skapa ett GitHub-repo och ladda upp ALLA filer i den här mappen till repo-roten.
2. Öppna fliken Actions och välj workflow “Build Magiska Lekparken APK”.
3. Tryck Run workflow (eller vänta på att bygget körs automatiskt efter push).
4. Öppna det färdiga workflow-körningen, gå till Artifacts och ladda ner Magiska-Lekparken-APK.
5. Packa upp ZIP-filen och installera app-debug.apk på Android. Android kan fråga om tillåtelse att installera appar från den källan.

Detta är en test-/debug-APK. För Google Play krävs en separat signerad release-build.
