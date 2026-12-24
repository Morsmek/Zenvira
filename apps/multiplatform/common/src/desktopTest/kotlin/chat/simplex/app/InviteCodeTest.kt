package chat.simplex.app

import chat.simplex.common.views.newchat.inviteCodeInput
import kotlin.test.Test
import kotlin.test.assertEquals

class InviteCodeTest {
  @Test
  fun testInviteCodeInput() {
    assertEquals("K7Q", inviteCodeInput("k7q"))
    assertEquals("K7QF2MXD", inviteCodeInput("k7qf-2mxd"))
    assertEquals("K7QF2MXD", inviteCodeInput(" K7QF 2MXD "))
    assertEquals("K7QF2MXD", inviteCodeInput("K7QF2MXD9"))
    assertEquals("K7QF2MXD", inviteCodeInput("Chat with me on 4D2D. Open the app, tap \"I have a code\" and enter: K7QF-2MXD"))
  }
}
