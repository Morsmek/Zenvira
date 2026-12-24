package chat.simplex.common.views.chatlist

import androidx.compose.foundation.layout.*
import androidx.compose.material.MaterialTheme
import androidx.compose.material.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.TextStyle
import dev.icerock.moko.resources.compose.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import chat.simplex.common.ui.theme.*
import chat.simplex.common.model.ChatInfo
import chat.simplex.common.model.getTimestampText
import chat.simplex.common.views.helpers.*
import chat.simplex.res.*

@Composable
fun ContactRequestView(contactRequest: ChatInfo.ContactRequest) {
  Row(verticalAlignment = Alignment.CenterVertically) {
    ChatInfoImage(contactRequest, size = CHAT_LIST_AVATAR_SIZE * fontSizeSqrtMultiplier)
    Column(
      modifier = Modifier
        .padding(start = 12.dp, end = 8.sp.toDp())
        .weight(1F)
    ) {
      NameWithBadge(
        contactRequest.chatViewName,
        contactRequest.nameBadge,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
        style = ChatListTitleStyle,
        color = MaterialTheme.colors.primary,
      )
      Text(
        stringResource(MR.strings.contact_wants_to_connect_with_you),
        Modifier.padding(top = 2.sp.toDp()),
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
        style = TextStyle(
          fontFamily = Inter,
          fontSize = 14.5.sp,
          color = MessagePreviewColor,
          lineHeight = 20.sp
        )
      )
    }
    val ts = getTimestampText(contactRequest.contactRequest.updatedAt)
    ChatListTimestampView(ts)
  }
}
