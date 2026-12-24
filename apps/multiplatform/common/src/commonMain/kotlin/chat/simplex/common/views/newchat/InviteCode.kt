package chat.simplex.common.views.newchat

import androidx.compose.desktop.ui.tooling.preview.Preview
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.*
import androidx.compose.material.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.*
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import chat.simplex.common.model.*
import chat.simplex.common.platform.*
import chat.simplex.common.ui.theme.*
import chat.simplex.common.views.helpers.*
import chat.simplex.common.views.onboarding.OnboardingActionButton
import chat.simplex.res.*
import dev.icerock.moko.resources.compose.painterResource
import dev.icerock.moko.resources.compose.stringResource
import kotlinx.coroutines.*
import kotlinx.datetime.Instant

private const val INVITE_CODE_LENGTH = 8

private val inviteCodeInText = Regex("(?<![0-9A-Za-z-])[0-9A-Za-z]{4}-[0-9A-Za-z]{4}(?![0-9A-Za-z-])")

/** The code symbols in what was typed or pasted, which can be the whole message with the code */
fun inviteCodeInput(str: String): String =
  (inviteCodeInText.findAll(str).lastOrNull()?.value ?: str)
    .filter { it in '0'..'9' || it in 'a'..'z' || it in 'A'..'Z' }
    .uppercase()
    .take(INVITE_CODE_LENGTH)

private object InviteCodeTransformation: VisualTransformation {
  private const val HALF = INVITE_CODE_LENGTH / 2

  override fun filter(text: AnnotatedString): TransformedText {
    if (text.length <= HALF) return TransformedText(text, OffsetMapping.Identity)
    return TransformedText(
      AnnotatedString(text.text.take(HALF) + "-" + text.text.drop(HALF)),
      object: OffsetMapping {
        override fun originalToTransformed(offset: Int): Int = if (offset <= HALF) offset else offset + 1
        override fun transformedToOriginal(offset: Int): Int = if (offset <= HALF) offset else offset - 1
      }
    )
  }
}

@Composable
private fun codeTextStyle() = TextStyle(
  fontSize = 34.sp,
  fontFamily = FontFamily.Monospace,
  fontWeight = FontWeight.Bold,
  letterSpacing = 2.sp,
  textAlign = TextAlign.Center,
  color = MaterialTheme.colors.onBackground
)

@Composable
private fun CodePanel(modifier: Modifier = Modifier, content: @Composable BoxScope.() -> Unit) {
  Box(
    Modifier
      .padding(horizontal = DEFAULT_PADDING)
      .fillMaxWidth()
      .heightIn(min = 88.dp)
      .clip(RoundedCornerShape(18.dp))
      .background(MaterialTheme.colors.secondary.copy(alpha = 0.12f))
      .then(modifier),
    contentAlignment = Alignment.Center,
    content = content
  )
}

@Composable
private fun CodeHint(text: String) {
  Text(
    text,
    Modifier.fillMaxWidth().padding(horizontal = DEFAULT_PADDING, vertical = DEFAULT_PADDING_HALF),
    style = MaterialTheme.typography.body2,
    color = MaterialTheme.colors.secondary,
    textAlign = TextAlign.Center,
    lineHeight = 20.sp
  )
}

@Composable
private fun ShowLinkButton(showLink: MutableState<Boolean>) {
  Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
    TextButton({ showLink.value = !showLink.value }) {
      Text(
        stringResource(if (showLink.value) MR.strings.invite_code_hide_link else MR.strings.invite_code_use_link),
        color = MaterialTheme.colors.primary,
        fontWeight = FontWeight.Medium
      )
    }
  }
}

/** The code of the pending invitation, with the link and QR code, [linkContent], shown on request or when there is no code */
@Composable
fun InviteCodeView(rhId: Long?, connId: Long, linkContent: @Composable () -> Unit) {
  val code = remember(connId) { mutableStateOf<Pair<String, Instant>?>(null) }
  val failed = remember(connId) { mutableStateOf(false) }
  LaunchedEffect(connId, failed.value) {
    if (code.value == null && !failed.value) {
      val c = withContext(Dispatchers.Default) { chatModel.controller.apiGetInviteCode(rhId, connId) }
      code.value = c
      failed.value = c == null
    }
  }
  InviteCodeLayout(code.value, failed.value, retry = { failed.value = false }, linkContent)
}

@Composable
fun InviteCodeLayout(code: Pair<String, Instant>?, failed: Boolean, retry: () -> Unit, linkContent: @Composable () -> Unit) {
  val showLink = rememberSaveable { mutableStateOf(false) }
  val clipboard = LocalClipboardManager.current
  if (failed) {
    CodeHint(stringResource(MR.strings.invite_code_failed))
    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
      TextButton(retry) { Text(stringResource(MR.strings.retry_verb), color = MaterialTheme.colors.primary) }
    }
    linkContent()
    return
  }
  CodeHint(stringResource(MR.strings.invite_code_give))
  if (code == null) {
    CodePanel { CircularProgressIndicator(Modifier.size(28.dp), color = MaterialTheme.colors.secondary, strokeWidth = 3.dp) }
  } else {
    fun copy() {
      chatModel.markShowingInvitationUsed()
      clipboard.setText(AnnotatedString(code.first))
      showToast(generalGetString(MR.strings.copied))
    }
    CodePanel(Modifier.clickable { copy() }) { Text(code.first, style = codeTextStyle(), maxLines = 1) }
    CodeHint(stringResource(MR.strings.invite_code_valid_until).format(localDate(code.second)))
    Column(Modifier.fillMaxWidth().padding(horizontal = DEFAULT_PADDING), horizontalAlignment = Alignment.CenterHorizontally) {
      OnboardingActionButton(
        if (appPlatform.isAndroid) Modifier.fillMaxWidth() else Modifier.widthIn(min = 300.dp),
        labelId = if (appPlatform.isAndroid) MR.strings.invite_code_share else MR.strings.invite_code_copy,
        onboarding = null,
        icon = painterResource(if (appPlatform.isAndroid) MR.images.ic_share else MR.images.ic_content_copy),
        onclick = {
          if (appPlatform.isAndroid) {
            chatModel.markShowingInvitationUsed()
            clipboard.shareText(generalGetString(MR.strings.invite_code_share_text).format(code.first))
          } else {
            copy()
          }
        }
      )
    }
  }
  Spacer(Modifier.height(DEFAULT_PADDING_HALF))
  ShowLinkButton(showLink)
  if (showLink.value) linkContent()
}

/** The field for the code, with the fields for links and QR codes, [linkContent], shown on request */
@Composable
fun EnterInviteCodeView(rhId: Long?, close: () -> Unit, linkContent: @Composable () -> Unit) {
  val code = rememberSaveable { mutableStateOf("") }
  val inProgress = remember { mutableStateOf(false) }
  val scope = rememberCoroutineScope()
  val focusRequester = remember { FocusRequester() }

  fun connectWith(link: suspend () -> String?) {
    if (inProgress.value) return
    inProgress.value = true
    scope.launch {
      try {
        withContext(Dispatchers.Default) {
          val l = link()
          if (l != null) planAndConnect(rhId, l, close = close, connectNow = true)
        }
      } finally {
        inProgress.value = false
      }
    }
  }

  EnterInviteCodeLayout(
    code,
    inProgress = inProgress.value || connectProgressManager.showConnectProgress != null,
    onInput = { str ->
      val target = if (str.length > INVITE_CODE_LENGTH + 1) strConnectTarget(str.trim()) else null
      if (target is ConnectTarget.Link) connectWith { target.text } else code.value = inviteCodeInput(str)
    },
    connect = { connectWith { chatModel.controller.apiGetInviteCodeLink(rhId, code.value) } },
    focusRequester = focusRequester,
    linkContent = linkContent
  )
  LaunchedEffect(Unit) {
    delay(300)
    focusRequester.requestFocus()
  }
}

@Composable
fun EnterInviteCodeLayout(
  code: State<String>,
  inProgress: Boolean,
  onInput: (String) -> Unit,
  connect: () -> Unit,
  focusRequester: FocusRequester = remember { FocusRequester() },
  linkContent: @Composable () -> Unit
) {
  val showLink = rememberSaveable { mutableStateOf(false) }
  val ready = code.value.length == INVITE_CODE_LENGTH && !inProgress
  CodeHint(stringResource(MR.strings.invite_code_enter))
  CodePanel(Modifier.clickable { focusRequester.requestFocus() }) {
    if (code.value.isEmpty()) {
      Text("XXXX-XXXX", style = codeTextStyle(), color = MaterialTheme.colors.secondary.copy(alpha = 0.35f), maxLines = 1)
    }
    BasicTextField(
      value = code.value,
      onValueChange = onInput,
      modifier = Modifier.fillMaxWidth().focusRequester(focusRequester),
      textStyle = codeTextStyle(),
      singleLine = true,
      cursorBrush = SolidColor(MaterialTheme.colors.primary),
      visualTransformation = InviteCodeTransformation,
      keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false, imeAction = ImeAction.Done),
      keyboardActions = KeyboardActions(onDone = { if (ready) connect() })
    )
  }
  Spacer(Modifier.height(DEFAULT_PADDING))
  Column(Modifier.fillMaxWidth().padding(horizontal = DEFAULT_PADDING), horizontalAlignment = Alignment.CenterHorizontally) {
    OnboardingActionButton(
      if (appPlatform.isAndroid) Modifier.fillMaxWidth() else Modifier.widthIn(min = 300.dp),
      labelId = if (inProgress) MR.strings.invite_code_connecting else MR.strings.connect_button,
      onboarding = null,
      enabled = ready,
      onclick = connect
    )
  }
  Spacer(Modifier.height(DEFAULT_PADDING_HALF))
  ShowLinkButton(showLink)
  if (showLink.value) linkContent()
}

@Preview
@Composable
fun PreviewInviteCode() {
  SimpleXTheme {
    Column(Modifier.padding(vertical = DEFAULT_PADDING)) {
      InviteCodeLayout("K7QF-2MXD" to Instant.parse("2027-01-15T12:00:00Z"), failed = false, retry = {}) {}
      Spacer(Modifier.height(DEFAULT_PADDING * 2))
      EnterInviteCodeLayout(remember { mutableStateOf("K7QF2") }, inProgress = false, onInput = {}, connect = {}) {}
      Spacer(Modifier.height(DEFAULT_PADDING * 2))
      EnterInviteCodeLayout(remember { mutableStateOf("") }, inProgress = false, onInput = {}, connect = {}) {}
    }
  }
}
