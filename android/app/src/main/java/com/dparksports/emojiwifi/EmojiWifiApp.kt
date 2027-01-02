package com.dparksports.emojiwifi

import android.Manifest
import android.content.Intent
import android.os.Handler
import android.os.Looper
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.Checkbox
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private enum class AppTab(val label: String) {
    Generate("Generate"),
    Scan("Scan"),
    History("History"),
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EmojiWifiApp() {
    var tab by rememberSaveable { mutableIntStateOf(0) }

    Scaffold(
        bottomBar = {
            NavigationBar {
                AppTab.entries.forEachIndexed { index, entry ->
                    NavigationBarItem(
                        selected = tab == index,
                        onClick = { tab = index },
                        icon = { Text(entry.label.take(1), fontSize = 18.sp) },
                        label = { Text(entry.label) },
                    )
                }
            }
        },
    ) { padding ->
        when (tab) {
            0 -> GenerateTab(Modifier.padding(padding))
            1 -> ScanTab(Modifier.padding(padding))
            2 -> HistoryTab(Modifier.padding(padding))
        }
    }
}

// MARK: - Generate

private enum class NameStyle(val label: String) {
    Combination("Combination"),
    Single("Single Emoji"),
    Random("Random Length"),
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun GenerateTab(modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    val history = remember { HistoryStore(context) }
    var historyEntries by remember { mutableStateOf(history.load()) }

    var generator by remember { mutableStateOf<EmojiGenerator?>(null) }
    LaunchedEffect(Unit) {
        generator = withContext(Dispatchers.IO) {
            EmojiGenerator.fromJson(
                context.assets.open("EmojiCatalog.json").use { it.readBytes().decodeToString() },
                context.assets.open("combos.csv").use { it.readBytes().decodeToString() },
            )
        }
    }

    var wifiName by rememberSaveable { mutableStateOf("") }
    var wifiDescription by rememberSaveable { mutableStateOf("") }
    var password by rememberSaveable { mutableStateOf("") }
    var passwordLength by rememberSaveable { mutableFloatStateOf(20f) }
    var includeUppercase by rememberSaveable { mutableStateOf(true) }
    var includeLowercase by rememberSaveable { mutableStateOf(true) }
    var includeNumbers by rememberSaveable { mutableStateOf(true) }
    var includeSpecialChars by rememberSaveable { mutableStateOf(true) }
    var skipUsedEmojis by rememberSaveable { mutableStateOf(true) }
    var style by rememberSaveable { mutableStateOf(NameStyle.Combination) }
    var qrImage by remember { mutableStateOf<ImageBitmap?>(null) }

    val usedEmojis = generator?.findUsedEmojis(historyEntries.map { it.wifiName }) ?: emptySet()

    fun regeneratePassword() {
        password = PasswordGenerator.generateWiFiPassword(
            length = passwordLength.toInt(),
            includeUppercase = includeUppercase,
            includeLowercase = includeLowercase,
            includeNumbers = includeNumbers,
            includeSpecialChars = includeSpecialChars,
        )
    }

    fun finalizeName(name: String, description: String) {
        wifiName = name
        wifiDescription = description
        regeneratePassword()
        historyEntries = history.add(
            historyEntries,
            HistoryEntry(
                wifiName = name,
                password = password,
                description = description,
                source = "Generated",
                timestamp = System.currentTimeMillis(),
                id = UUID.randomUUID().toString(),
            ),
        )
        history.save(historyEntries)
    }

    fun generateName() {
        val gen = generator ?: return
        when (style) {
            NameStyle.Combination -> {
                val combo = gen.randomCombo()
                finalizeName(combo.emojis, combo.name)
            }
            NameStyle.Single -> {
                val emoji = gen.generateSingleEmojiName(
                    excluding = if (skipUsedEmojis) usedEmojis else emptySet(),
                )
                finalizeName(emoji, gen.description(emoji))
            }
            NameStyle.Random -> {
                val name = gen.generateRandomLengthName(
                    excluding = if (skipUsedEmojis) usedEmojis else emptySet(),
                )
                finalizeName(name, "Random combination of emojis")
            }
        }
    }

    // QR follows the current name/password; encode off the main thread.
    LaunchedEffect(wifiName, password) {
        if (CredentialValidator.isSSIDValid(wifiName) && password.isNotEmpty()) {
            val name = wifiName
            val pw = password
            qrImage = withContext(Dispatchers.Default) {
                QrCodes.wifiQrBitmap(name, pw).asImageBitmap()
            }
        } else {
            qrImage = null
        }
    }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("Generate", fontSize = 28.sp, fontWeight = FontWeight.Bold)

        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(wifiName.ifEmpty { "🛜" }, fontSize = 40.sp, fontWeight = FontWeight.Bold)
                Text(
                    wifiDescription.ifEmpty { "Tap Generate for an emoji WiFi name" },
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    NameStyle.entries.forEach { candidate ->
                        FilterChip(
                            selected = style == candidate,
                            onClick = { style = candidate },
                            label = { Text(candidate.label) },
                        )
                    }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = { generateName() }) { Text("Generate name") }
                    TextButton(onClick = { regeneratePassword() }) {
                        Icon(Icons.Filled.Refresh, contentDescription = null)
                        Spacer(Modifier.width(4.dp))
                        Text("New password")
                    }
                }
            }
        }

        if (qrImage != null) {
            Card(Modifier.fillMaxWidth()) {
                Column(
                    Modifier
                        .fillMaxWidth()
                        .padding(16.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(8.dp),
                ) {
                    Image(
                        bitmap = qrImage!!,
                        contentDescription = "WiFi QR code",
                        modifier = Modifier.size(260.dp),
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        TextButton(onClick = { clipboard.setText(AnnotatedString(wifiName)) }) {
                            Text("Copy name")
                        }
                        TextButton(onClick = { clipboard.setText(AnnotatedString(password)) }) {
                            Text("Copy password")
                        }
                        TextButton(onClick = { sharePayload(context, wifiName, password) }) {
                            Text("Share")
                        }
                    }
                }
            }
        }

        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text("Password", fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                OutlinedTextField(
                    value = password,
                    onValueChange = { password = it },
                    label = { Text("Password") },
                    isError = CredentialValidator.passwordMessage(password) != null,
                    supportingText = {
                        val problem = CredentialValidator.passwordMessage(password)
                        val warning = CredentialValidator.passwordWarning(password)
                        Text(problem ?: warning ?: "8–63 characters, at least one per selected class")
                    },
                    modifier = Modifier.fillMaxWidth(),
                )
                Text("Length: ${passwordLength.toInt()}")
                Slider(
                    value = passwordLength,
                    onValueChange = { passwordLength = it },
                    valueRange = 8f..63f,
                )
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Checkbox(includeUppercase, { includeUppercase = it })
                    Text("A–Z")
                    Spacer(Modifier.width(8.dp))
                    Checkbox(includeLowercase, { includeLowercase = it })
                    Text("a–z")
                    Spacer(Modifier.width(8.dp))
                    Checkbox(includeNumbers, { includeNumbers = it })
                    Text("0–9")
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Checkbox(includeSpecialChars, { includeSpecialChars = it })
                    Text("!@#$…")
                    Spacer(Modifier.width(16.dp))
                    Checkbox(skipUsedEmojis, { skipUsedEmojis = it })
                    Text("Skip used emojis")
                }
            }
        }

        val ssidProblem = CredentialValidator.ssidMessage(wifiName)
        if (ssidProblem != null && wifiName.isNotEmpty()) {
            Text(ssidProblem, color = MaterialTheme.colorScheme.error)
        }
        Spacer(Modifier.height(24.dp))
    }
}

private fun sharePayload(context: android.content.Context, ssid: String, password: String) {
    val send = Intent(Intent.ACTION_SEND).apply {
        type = "text/plain"
        putExtra(Intent.EXTRA_TEXT, WiFiQRPayload.build(ssid = ssid, password = password))
    }
    context.startActivity(Intent.createChooser(send, "Share WiFi QR text"))
}

// MARK: - Scan

@Composable
private fun ScanTab(modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    val history = remember { HistoryStore(context) }

    var hasCameraPermission by remember {
        mutableStateOf(
            ContextCompat.checkSelfPermission(context, Manifest.permission.CAMERA) ==
                android.content.pm.PackageManager.PERMISSION_GRANTED,
        )
    }
    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission(),
    ) { granted -> hasCameraPermission = granted }

    var scannedText by remember { mutableStateOf<String?>(null) }
    var scanKey by remember { mutableIntStateOf(0) }
    val parsed = remember(scannedText) { WiFiQRPayload.parse(scannedText ?: "") }

    Column(
        modifier = modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text("Scan", fontSize = 28.sp, fontWeight = FontWeight.Bold)

        if (hasCameraPermission) {
            CameraScanView(
                resetKey = scanKey,
                modifier = Modifier
                    .fillMaxWidth()
                    .aspectRatio(3f / 4f),
                onScanned = { text ->
                    // The analyzer fires once per arm, so this is safe here.
                    Handler(Looper.getMainLooper()).post {
                        scannedText = text
                        val (ssid, pwd) = WiFiQRPayload.parse(text)
                        if (ssid != null) {
                            history.save(
                                history.add(
                                    history.load(),
                                    HistoryEntry(
                                        wifiName = ssid,
                                        password = pwd ?: "",
                                        description = "Scanned from QR",
                                        source = "Scan",
                                        timestamp = System.currentTimeMillis(),
                                        id = UUID.randomUUID().toString(),
                                    ),
                                ),
                            )
                        }
                    }
                },
            )
        } else {
            Card(Modifier.fillMaxWidth()) {
                Column(
                    Modifier
                        .fillMaxWidth()
                        .padding(16.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Text("The scanner needs your camera.")
                    Spacer(Modifier.height(8.dp))
                    Button(onClick = {
                        permissionLauncher.launch(Manifest.permission.CAMERA)
                    }) { Text("Grant camera permission") }
                }
            }
        }

        if (scannedText != null) {
            Card(Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text("Scanned", fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                    Text("SSID: ${parsed.first ?: "—"}", fontSize = 16.sp)
                    Text("Password: ${parsed.second ?: "—"}", fontSize = 16.sp)
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        if (parsed.first != null) {
                            TextButton(onClick = {
                                clipboard.setText(AnnotatedString(parsed.first ?: ""))
                            }) { Text("Copy SSID") }
                        }
                        if (parsed.second != null) {
                            TextButton(onClick = {
                                clipboard.setText(AnnotatedString(parsed.second ?: ""))
                            }) { Text("Copy password") }
                        }
                        TextButton(onClick = {
                            scannedText = null
                            scanKey++
                        }) { Text("Scan again") }
                    }
                }
            }
        }
        Spacer(Modifier.height(24.dp))
    }
}

// MARK: - History

@Composable
private fun HistoryTab(modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    val history = remember { HistoryStore(context) }
    var entries by remember { mutableStateOf(history.load()) }
    val dateFormat = remember { SimpleDateFormat("MMM d, HH:mm", Locale.getDefault()) }

    Column(
        modifier = modifier
            .fillMaxSize()
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text("History", fontSize = 28.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            if (entries.isNotEmpty()) {
                TextButton(onClick = {
                    entries = emptyList()
                    history.save(entries)
                }) { Text("Clear all") }
            }
        }

        if (entries.isEmpty()) {
            Text(
                "No networks yet — generate or scan one.",
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }

        LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(entries, key = { it.id }) { entry ->
                Card(Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(Modifier.weight(1f)) {
                                Text(entry.wifiName, fontSize = 24.sp, fontWeight = FontWeight.Bold)
                                Text(
                                    "${entry.description} · ${entry.source} · ${dateFormat.format(Date(entry.timestamp))}",
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                )
                            }
                            TextButton(onClick = {
                                clipboard.setText(AnnotatedString(entry.password))
                            }) { Text("Copy") }
                            IconButtonCompat {
                                entries = entries.filterNot { it.id == entry.id }
                                history.save(entries)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun IconButtonCompat(onClick: () -> Unit) {
    TextButton(onClick = onClick) {
        Icon(Icons.Filled.Delete, contentDescription = "Delete")
    }
}
