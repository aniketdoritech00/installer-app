package com.doritech.installer.sms

import android.content.Context
import com.doritech.installer.data.local.CommandLocalDataSource

data class PendingCommandNative(
    val id: Long,
    val panelId: Long,
    val command: String,
    val commandKey: String,
    val status: String,
    val attempt: Int,
    val maxAttempts: Int,
    val priority: Int,
    val lastSentAt: Long?,
    val deadlineAt: Long?,
    val createdAt: Long,
    val resolvedAt: Long?
)

/**
 * Adapter delegating to CommandLocalDataSource for backwards compatibility.
 */
object PendingCommandDatabaseHelper {

    fun resolvePanelId(context: Context, senderPhone: String): Long? {
        return CommandLocalDataSource.resolvePanelId(context, senderPhone)
    }

    fun matchAndResolvePendingCommand(context: Context, panelId: Long, rawSms: String): Long? {
        return CommandLocalDataSource.matchAndResolvePendingCommand(context, panelId, rawSms)
    }

    fun getActiveWaitingCommand(context: Context, panelId: Long): PendingCommandNative? {
        return CommandLocalDataSource.getActiveWaitingCommand(context, panelId)
    }

    fun getNextQueuedCommand(context: Context, panelId: Long): PendingCommandNative? {
        return CommandLocalDataSource.getNextQueuedCommand(context, panelId)
    }

    fun getAllActiveCommands(context: Context): List<PendingCommandNative> {
        return CommandLocalDataSource.getAllActiveCommands(context)
    }

    fun updateCommandStatus(
        context: Context,
        id: Long,
        status: String,
        attempt: Int? = null,
        lastSentAt: Long? = null,
        deadlineAt: Long? = null,
        resolvedAt: Long? = null
    ): Boolean {
        return CommandLocalDataSource.updateCommandStatus(
            context, id, status, attempt, lastSentAt, deadlineAt, resolvedAt
        )
    }
}
