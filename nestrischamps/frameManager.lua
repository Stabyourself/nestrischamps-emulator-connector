local frameManager = {}
frameManager.frame = nil
frameManager.dedupKey = nil

function frameManager.update(ms, gameNo)
    local tx, ty = getCurrentPosition()
    local gym = isTetrisGym()
    local gameMode = getGameMode()

    local frame = makeV5Frame({
        subtype = 0,
        playerNum = 0,
        gameid = gameNo,
        ctime = ms,
        isPal = getIsPal(gym),
        isInvisible = getIsInvisible(gym),
        noNextPiece = getNoNextPiece(),
        isReady = getIsReady(gym, gameMode),
        gameMode = gameMode,
        gameModeState = getGameModeState(),
        playState = getPieceState(),
        frameCounter = getFrameCounter(),
        score = getScore(gym),
        lines = getLines(),
        level = getLevel(),
        autoRepeatX = getInstantDas(),
        preview = getNextPiece(),
        tetriminoOrientation = getCurrentPiece(),
        completedRowXClear = getLineClearAnimation(),
        tetriminoX = tx,
        tetriminoY = ty,
        completedRows = getRawCompletedRows(),
        heldButtons = getHeldButtons(),
        rawPlayfield = getRawPlayfield(),
    })

    frameManager.frame = frame
    frameManager.dedupKey = v5DedupKey(frame)
end

return frameManager
