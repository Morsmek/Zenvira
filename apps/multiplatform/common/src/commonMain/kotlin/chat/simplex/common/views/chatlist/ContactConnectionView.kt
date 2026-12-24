package chat.simplex.common.views.chatlist

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.material.Icon
import androidx.compose.material.MaterialTheme
import androidx.compose.material.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import chat.simplex.common.ui.theme.*
import chat.simplex.common.model.PendingContactConnection
import chat.simplex.common.model.getTimestampText
import chat.simplex.common.views.helpers.*
import chat.simplex.res.*
import dev.icerock.moko.resources.compose.painterResource

@Composable
fun ContactConnectionView(contactConnection: PendingContactConnection) {
  Row(verticalAlignment = Alignment.CenterVertically) {
    Box(Modifier.size(CHAT_LIST_AVATAR_SIZE * fontSizeSqrtMultiplier).background(MaterialTheme.colors.secondaryVariant, ChatListRowShape), contentAlignment = Alignment.Center) {
      Icon(painterResource(if (contactConnection.initiated) MR.images.ic_add_link else MR.images.ic_link), null, Modifier.size(26.dp * fontSizeSqrtMultiplier), tint = MaterialTheme.colors.secondary)
    }
    Column(
      modifier = Modifier
        .padding(start = 12.dp, end = 8.sp.toDp())
        .weight(1F)
    ) {
      Text(
        contactConnection.displayName,
        maxLines = 1,
        overflow = TextOverflow.Ellipsis,
        style = ChatListTitleStyle,
        color = MaterialTheme.colors.secondary
      )
      Text(
        contactConnection.description,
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
    Column(horizontalAlignment = Alignment.End) {
      val ts = getTimestampText(contactConnection.updatedAt)
      ChatListTimestampView(ts)
      IncognitoIcon(contactConnection.incognito)
    }
  }
}
