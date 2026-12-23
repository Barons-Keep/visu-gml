///@package io.alkapivo.visu
show_debug_message("init VisuIO.gml")


#macro BeanVisuIO "VisuIO"
///@param {?Struct} [config]
function VisuIO(config = null): Service(config) constructor {

  ///@type {Map}
  keyboards = new Map(String, Keyboard, {
    "player": new Keyboard({
      keys: {
        up: Visu.settings.getValue("visu.keyboard.player.up", KeyboardKeyType.ARROW_UP),
        down: Visu.settings.getValue("visu.keyboard.player.down", KeyboardKeyType.ARROW_DOWN),
        left: Visu.settings.getValue("visu.keyboard.player.left", KeyboardKeyType.ARROW_LEFT),
        right: Visu.settings.getValue("visu.keyboard.player.right", KeyboardKeyType.ARROW_RIGHT),
        action: Visu.settings.getValue("visu.keyboard.player.action", ord("Z")),
        bomb: Visu.settings.getValue("visu.keyboard.player.bomb", ord("X")),
        focus: Visu.settings.getValue("visu.keyboard.player.focus", KeyboardKeyType.SHIFT),
        openMenu: KeyboardKeyType.ESC,
      },
      updateEnd: function() {
        static initGamepad = function(context) {
          var gamepad = Struct.get(context, "gamepad")
          if (gamepad == null) {
            gamepad = {
              index: 1,
              previous: {
                up: false,
                down: false,
                left: false,
                right: false,
              },
              keyUpdater: new PrioritizedPressedVirtualKeyUpdater({
                keys: [
                  "up",
                  "down",
                  "left",
                  "right"
                ],
              }),
              axis: null,
              up: IC_GetAction("up"),
              down: IC_GetAction("down"),
              left: IC_GetAction("left"),
              right: IC_GetAction("right"),
              action: IC_GetAction("action"),
              focus: IC_GetAction("focus"),
              bomb: IC_GetAction("bomb"),
              openMenu: IC_GetAction("openMenu"),
            }

            Struct.set(context, "gamepad", gamepad)
          }

          return gamepad
        }

        static updateKeyboardKey = function(index, action, key) {
          if (action < 0.0 || action >= GMArray.size(__INPUTCANDY.actions)) {
            return
          }

          var _action = __INPUTCANDY.actions[action]
          var _actionOn = key.on
          var _actionPressed = key.pressed
          var _actionReleased = key.released
          if (Core.isType(_action.gamepad, GMArray)) {
            for (var idx = 0; idx < GMArray.size(_action.gamepad); idx++) {
              var ic_code = _action.gamepad[idx]
              var signal = __IC.GetSignal(index, ic_code)
              if (signal != null) {
                _actionOn = _actionOn || signal.is_held
                _actionPressed = _actionPressed || (signal.is_held && !signal.was_held)
                _actionReleased = _actionReleased || (!signal.is_held && signal.was_held)
              }
            }
          } else {
            var ic_code = _action.gamepad
            var signal = __IC.GetSignal(index, ic_code)
            if (signal != null) {
              _actionOn = _actionOn || signal.is_held
              _actionPressed = _actionPressed || (signal.is_held && !signal.was_held)
              _actionReleased = _actionReleased || (!signal.is_held && signal.was_held)
            }
          }

          if (_actionPressed || _actionReleased) {
            keyboard_lastkey = vk_nokey
          }

          key.on = _actionOn
          key.pressed = _actionPressed
          key.released = _actionReleased
        }

        static updateAxisKeyboardKey = function(axis, key, previous) {
          if (axis) {
            key.on = true
            key.pressed = !previous
            key.released = false
          } else if (previous) {
            key.on = false
            key.pressed = false
            key.released = true
          }

          return axis
        }

        var inputCandyLoader = Beans.get(BeanInputCandyLoader)
        if (inputCandyLoader == null
            || !inputCandyLoader.enabled
            || !inputCandyLoader.initialized) {
          var gamepad = Struct.get(this, "gamepad")
          if (gamepad != null && Struct.get(gamepad, "axis") != null) {
            gamepad.axis = null
          }

          return this
        }

        var keys = this.keys
        var gamepad = initGamepad(this)
        var index = gamepad.index
        var axis = __IC.GetAxisSignal(index, 0)
        var controls = Visu.settings.getValue("visu.gamepad.controls")
        var analogL = Struct.get(controls, "ANALOG_L")
        var analogR = Struct.get(controls, "ANALOG_R")
        var updatePrevious = false
        var AXIS_TRESHOLD = 0.3
        var AXIS_LERP = 0.2

        switch (analogL) {
          case VisuGamepadAnalogActions.MOVE:
            gamepad.previous.up = updateAxisKeyboardKey(axis.up, keys.up, gamepad.previous.up)
            gamepad.previous.down = updateAxisKeyboardKey(axis.down, keys.down, gamepad.previous.down)
            gamepad.previous.left = updateAxisKeyboardKey(axis.left, keys.left, gamepad.previous.left)
            gamepad.previous.right = updateAxisKeyboardKey(axis.right, keys.right, gamepad.previous.right)
            updatePrevious = true
            break
          case VisuGamepadAnalogActions.AIM:
            if (axis.value > AXIS_TRESHOLD) {
              global.gamepadPlayerAimMouse = false
              global.gamepadPlayerAimAngle = Math.lerpAngle(global.gamepadPlayerAimAngle, axis.angle, AXIS_LERP)
              global.gamepadPlayerAimAlpha = global.gamepadPlayerAimAlphaDefault
            } else if (!global.gamepadPlayerAimMouse) {
              global.gamepadPlayerAimMouse = MouseUtil.hasMoved()
            }
            break
        }

        switch (analogR) {
          case VisuGamepadAnalogActions.MOVE:
            gamepad.previous.up = updateAxisKeyboardKey(axis.rUp, keys.up, gamepad.previous.up)
            gamepad.previous.down = updateAxisKeyboardKey(axis.rDown, keys.down, gamepad.previous.down)
            gamepad.previous.left = updateAxisKeyboardKey(axis.rLeft, keys.left, gamepad.previous.left)
            gamepad.previous.right = updateAxisKeyboardKey(axis.rRight, keys.right, gamepad.previous.right)
            updatePrevious = true
            break
          case VisuGamepadAnalogActions.AIM:
            if (axis.rValue > AXIS_TRESHOLD) {
              global.gamepadPlayerAimMouse = false
              global.gamepadPlayerAimAngle = Math.lerpAngle(global.gamepadPlayerAimAngle, axis.rAngle, AXIS_LERP)
              global.gamepadPlayerAimAlpha = global.gamepadPlayerAimAlphaDefault
            } else if (!global.gamepadPlayerAimMouse) {
              global.gamepadPlayerAimMouse = global.gamepadPlayerAimMouse || MouseUtil.hasMoved()
            }
            break
        }

        updateKeyboardKey(index, gamepad.up, keys.up)
        updateKeyboardKey(index, gamepad.down, keys.down)
        updateKeyboardKey(index, gamepad.left, keys.left)
        updateKeyboardKey(index, gamepad.right, keys.right)
        updateKeyboardKey(index, gamepad.action, keys.action)
        updateKeyboardKey(index, gamepad.focus, keys.focus)
        updateKeyboardKey(index, gamepad.bomb, keys.bomb)
        updateKeyboardKey(index, gamepad.openMenu, keys.openMenu)

        gamepad.keyUpdater.updateKeyboard(this)
        gamepad.axis = axis

        return this
      },
    })
  })

  mouses = new Map(String, Mouse, {
    "player": new Mouse({
      up: Visu.settings.getValue("visu.mouse.player.up", MouseButtonType.NONE),
      down: Visu.settings.getValue("visu.mouse.player.down", MouseButtonType.NONE),
      left: Visu.settings.getValue("visu.mouse.player.left", MouseButtonType.NONE),
      right: Visu.settings.getValue("visu.mouse.player.right", MouseButtonType.NONE),
      action: Visu.settings.getValue("visu.mouse.player.action", MouseButtonType.NONE),
      bomb: Visu.settings.getValue("visu.mouse.player.bomb", MouseButtonType.NONE),
      focus: Visu.settings.getValue("visu.mouse.player.focus", MouseButtonType.NONE),
    })
  })

  ///@type {Keyboard}
  keyboard = new Keyboard({
    keys: { 
      fullscreen: KeyboardKeyType.F11,
      openMenu: KeyboardKeyType.ESC,
      anykey: KeyboardKeyType.SHIFT,
    },
    updateEnd: function() {
      static initGamepad = function(context) {
        var gamepad = Struct.get(context, "gamepad")
        if (gamepad == null) {
          gamepad = {
            index: 1,
            openMenu: IC_GetAction("openMenu"),
            anykey: IC_GetAction("anykey"),
          }

          Struct.set(context, "gamepad", gamepad)
        }

        return gamepad
      }

      static updateKeyboardKey = function(index, action, key) {
        if (action < 0.0 || action >= GMArray.size(__INPUTCANDY.actions)) {
          return
        }
        
        var _action = __INPUTCANDY.actions[action]
        var _actionOn = key.on
        var _actionPressed = key.pressed
        var _actionReleased = key.released
        if (Core.isType(_action.gamepad, GMArray)) {
          var actionsGamepadSize = GMArray.size(_action.gamepad)
          for (var idx = 0; idx < actionsGamepadSize; idx++) {
            var ic_code = _action.gamepad[idx]
            var signal = __IC.GetSignal(index, ic_code)
            if (signal != null) {
              _actionOn = _actionOn || signal.is_held
              _actionPressed = _actionPressed || (signal.is_held && !signal.was_held)
              _actionReleased = _actionReleased || (!signal.is_held && signal.was_held)
            }
          }
        } else {
          var ic_code = _action.gamepad
          var signal = __IC.GetSignal(index, ic_code)
          if (signal != null) {
            _actionOn = _actionOn || signal.is_held
            _actionPressed = _actionPressed || (signal.is_held && !signal.was_held)
            _actionReleased = _actionReleased || (!signal.is_held && signal.was_held)
          }
        }

        if (_actionPressed || _actionReleased) {
          keyboard_lastkey = vk_nokey
        }

        key.on = _actionOn
        key.pressed = _actionPressed
        key.released = _actionReleased
      }

      var inputCandyLoader = Beans.get(BeanInputCandyLoader)
      if (inputCandyLoader == null
          || !inputCandyLoader.enabled
          || !inputCandyLoader.initialized) {

        return this
      }

      var keys = this.keys
      var gamepad = initGamepad(this)
      var index = gamepad.index

      updateKeyboardKey(index, gamepad.openMenu, keys.openMenu)
      updateKeyboardKey(index, gamepad.anykey, keys.anykey)

      return this
    },
  })

  ///@type {Mouse}
  mouse = new Mouse({ 
    left: MouseButtonType.LEFT,
    right: MouseButtonType.RIGHT,
    wheelUp: MouseButtonType.WHEEL_UP,
    wheelDown: MouseButtonType.WHEEL_DOWN,
  })

  ///@type {Boolean}
  mouseMoved = false

  ///@type {Number}
  mouseMovedCooldown = Core.getProperty("visu.io.mouse-moved.cooldown", 4.0)

  ///@type {Boolean}
  hideCursor = false

    ///@private
  ///@type {Event}
  mousePressedLeftEvent = new Event("MousePressedLeft", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseReleasedLeftEvent = new Event("MouseReleasedLeft", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseDragLeftEvent = new Event("MouseDragLeft", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseDropLeftEvent = new Event("MouseDropLeft", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mousePressedRightEvent = new Event("MousePressedRight", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseReleasedRightEvent = new Event("MouseReleasedRight", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseWheelUpEvent = new Event("MouseWheelUp", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseWheelDownEvent = new Event("MouseWheelDown", { x: 0, y: 0})
    .setGC(false)

  ///@private
  ///@type {Event}
  mouseHoverOverEvent = new Event("MouseHoverOver", { x: 0, y: 0})
    .setGC(false)
  
  ///@private
  ///@param {Event} event
  ///@param {Number} _x
  ///@param {Number} _y
  ///@return {Event}
  getMouseEvent = function(event, _x, _y) {
    event.data.x = _x
    event.data.y = _y
    return event
  }

  ///@private
  ///@param {VisuController} controller
  ///@return {VisuIO}
  mouseEvent = function(controller) {
    var _x = MouseUtil.getMouseX() 
    var _y = MouseUtil.getMouseY()
    var uiService = controller.uiService
    var buttons = this.mouse.buttons
    if (buttons.left.pressed) {
      uiService.send(getMouseEvent(this.mousePressedLeftEvent, _x, _y))
    }

    if (buttons.left.released) {
      uiService.send(getMouseEvent(this.mouseReleasedLeftEvent, _x, _y))
      Beans.get(BeanDisplayService).setCursor(Cursor.DEFAULT)
    }

    if (buttons.left.drag) {
      uiService.send(getMouseEvent(this.mouseDragLeftEvent, _x, _y))
    }

    if (buttons.left.drop) {
      uiService.send(getMouseEvent(this.mouseDropLeftEvent, _x, _y))
    }

    if (buttons.right.pressed) {
      uiService.send(getMouseEvent(this.mousePressedRightEvent, _x, _y))
    }

    if (buttons.right.released) {
      uiService.send(getMouseEvent(this.mouseReleasedRightEvent, _x, _y))
    }
    
    if (buttons.wheelUp.on) {  
      uiService.send(getMouseEvent(this.mouseWheelUpEvent, _x, _y))
    }
    
    if (buttons.wheelDown.on) {  
      uiService.send(getMouseEvent(this.mouseWheelDownEvent, _x, _y))
    }

    if (MouseUtil.hasMoved()) {  
      this.hideCursor = false
      if (this.mouseMoved != 0) {
        return this
      }

      this.mouseMoved = this.mouseMovedCooldown
      uiService.mouseEventHandler(this.mouseHoverOverEvent, _x, _y)
      return this
    }

    if (this.mouseMoved > 0) {
      this.mouseMoved = clamp(this.mouseMoved - 1, 0, this.mouseMovedCooldown)
    }

    var inputCandyLoader = Beans.get(BeanInputCandyLoader)
    if (this.hideCursor
        || inputCandyLoader == null
        || !inputCandyLoader.enabled 
        || !inputCandyLoader.initialized
        || !inputCandyLoader.anykey()) {
      return this
    }

    this.hideCursor = true
    return this
  }

  ///@private
  ///@param {VisuController} controller
  ///@return {VisuIO}
  fullscreenKeyboardEvent = function(controller) {
    if (Core.getRuntimeType() == RuntimeType.GXGAMES
        || !this.keyboard.keys.fullscreen.pressed) {
      return this
    }

    var fullscreen = Beans.get(BeanDisplayService).getFullscreen()
    Logger.debug(BeanVisuIO, String.template("DisplayService::setFullscreen({0})", fullscreen ? "false" : "true"))
    
    Beans.get(BeanDisplayService).setFullscreen(!fullscreen)
    if (fullscreen
        && Visu.settings.getValue("visu.borderless-window")) {
      Beans.get(BeanDisplayService).center()
    }

    Visu.settings.setValue("visu.fullscreen", !fullscreen).save()

    return this
  }

  ///@private
  ///@param {VisuController} controller
  ///@return {VisuIO}
  functionKeyboardEvent = function(controller) {
    var menu = controller.menu
    if (!this.keyboard.keys.openMenu.pressed 
        || !controller.visuRenderer.initTimer.finished
        || menu.remapKey != null) {
      return this
    }

    var factory = menu.factories.get("menu-main")
    var state = controller.fsm.getStateName()
    switch (state) {
      case "idle":
        if (!menu.enabled || controller.visuRenderer.blur.target == 0.0) {
          menu.send(factory())
          break
        }

        menu.send(new Event("back"))
        controller.sfxService.play("menu-select-entry")
        break
      case "game-over":
        if (!menu.enabled || menu.back == null) {
          break
        }

        menu.send(new Event("back") )
        controller.sfxService.play("menu-select-entry")
        break
      case "play":
        var fsmState = controller.fsm.currentState
        if (fsmState.state.get("promises-resolved") != "success") {
          break
        }

        var editor = Beans.get(Visu.modules().editor.controller)
        if (editor != null && editor.renderUI) {
          break
        }

        controller.send(new Event("pause", factory()))
        break
      case "paused":
        if (!menu.enabled) {
          menu.send(factory())
          break
        }

        if (menu.back != null) {
          menu.send(new Event("back"))
          controller.sfxService.play("menu-select-entry")
          break
        }
        
        if (controller.trackService.track.audio.isLoaded() 
            && 0.0 < abs(controller.trackService.time - controller.trackService.duration)) {
          controller.send(new Event("play"))
          menu.send(new Event("back"))
          controller.sfxService.play("menu-select-entry")
          break
        }

        var editor = Beans.get(Visu.modules().editor.controller)
        var editorIO = Beans.get(Visu.modules().editor.io)
        if (editor != null && editorIO != null) {
          menu.send(new Event("back"))
          controller.sfxService.play("menu-select-entry")
          controller.send(new Event("rewind", {
            resume: true,
            timestamp: 0.0,
          }))
          break
        }

        menu.send(factory())
        break
    }

    return this
  }

  ///@return {VisuIO}
  updateBegin = function() {
    var controller = Beans.get(BeanVisuController)
    var isController = controller != null
    try {
      //EVENT_COUNTER.log().reset()
      this.keyboard.update()
      this.mouse.update()
      GMTFContext.updateBegin()
      
      if (!isController || controller.fsm.getStateName() == "scene-close") {
        return this
      }

      this.fullscreenKeyboardEvent(controller)
      this.functionKeyboardEvent(controller)
      this.mouseEvent(controller)
    } catch (exception) {
      var message = $"'{BeanVisuIO}::update()' fatal error: {exception.message}"
      Logger.error(BeanVisuIO, message)
      Core.printStackTrace().printException(exception)
      if (!isController) {
        return this
      }

      controller.send(new Event("spawn-popup", { message: message }))
    }

    return this
  }
}
