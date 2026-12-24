package chat.simplex.app

import androidx.compose.ui.graphics.Color
import chat.simplex.common.model.*
import chat.simplex.common.ui.theme.ReadReceiptBlue
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotEquals

class ReadReceiptsTest {
  private val delivered = CIStatus.SndRcvd(MsgReceiptStatus.Ok, SndCIStatusProgress.Complete)
  private val read = CIStatus.SndRcvd(MsgReceiptStatus.Ok, SndCIStatusProgress.Complete, itemRead = true)

  @Test
  fun testStatusJSON() {
    val status = """"type":"sndRcvd","msgRcptStatus":"ok","sndProgress":"complete""""
    fun itemRead(s: String) = (json.decodeFromString(CIStatus.serializer(), s) as CIStatus.SndRcvd).itemRead
    assertEquals(null, itemRead("{$status}"))
    assertEquals(true, itemRead("""{$status,"itemRead":true}"""))
  }

  @Test
  fun testReadStatusIsKept() {
    assertEquals(true, shouldKeepOldSndCIStatus(read, delivered))
    assertEquals(false, shouldKeepOldSndCIStatus(delivered, read))
  }

  @Test
  fun testReadTicksAreBlue() {
    assertEquals(ReadReceiptBlue, read.statusIcon(Color.Green, Color.Gray)?.second)
    assertNotEquals(ReadReceiptBlue, delivered.statusIcon(Color.Green, Color.Gray)?.second)
  }

  @Test
  fun testOffByDefault() {
    assertEquals(false, Contact.sampleData.userAllowsFeature(ChatFeature.ReadReceipts))
    assertEquals(false, Contact.sampleData.featureEnabled(ChatFeature.ReadReceipts))
    assertEquals(null, ChatPreferences(null, null, null, null, null, null, commands = null).readReceipts)
  }

  @Test
  fun testOnOnlyWhenBothAllow() {
    fun enabled(user: FeatureAllowed, contact: FeatureAllowed) =
      FeatureEnabled.enabled(ChatFeature.ReadReceipts.asymmetric, SimpleChatPreference(user), SimpleChatPreference(contact))
    val off = FeatureEnabled(forUser = false, forContact = false)
    assertEquals(off, enabled(FeatureAllowed.YES, FeatureAllowed.NO))
    assertEquals(off, enabled(FeatureAllowed.ALWAYS, FeatureAllowed.NO))
    assertEquals(off, enabled(FeatureAllowed.NO, FeatureAllowed.YES))
    assertEquals(FeatureEnabled(forUser = true, forContact = true), enabled(FeatureAllowed.YES, FeatureAllowed.YES))
  }
}
