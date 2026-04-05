import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15
import Qt.labs.platform 1.1
import QtQuick.LocalStorage 2.0

Window {
    id: mainWindow
    width: 800
    height: 600
    visible: true
    title: qsTr("Note keeper")
    color: "white"
    property double defwhith: 800
    property double defheight: 600
    property var currentNoteId: null
    property string searchText: ""

    // Модель для списка заметок
    ListModel {
        id: notesModel
    }

    // Фильтрованная модель для поиска
    ListModel {
        id: filteredNotesModel
    }

    // Функция обновления отфильтрованного списка
    function updateFilteredNotes() {
        filteredNotesModel.clear()
        for(var i = 0; i < notesModel.count; i++) {
            var note = notesModel.get(i)
            if(searchText === "" ||
               note.title.toLowerCase().includes(searchText.toLowerCase()) ||
               note.content.toLowerCase().includes(searchText.toLowerCase())) {
                filteredNotesModel.append({
                    "id": note.id,
                    "title": note.title,
                    "content": note.content,
                    "date": note.date
                })
            }
        }
    }

    // Инициализация базы данных
    function initDatabase() {
        var db = LocalStorage.openDatabaseSync("NoteKeeper", "1.0", "Note Keeper Database", 1000000)
        db.transaction(function(tx) {
            tx.executeSql('CREATE TABLE IF NOT EXISTS notes(
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                title TEXT,
                content TEXT,
                date TEXT)')
        })
    }

    // Сохранение заметки
    function saveNoteToDB(title, content) {
        if (title === "") {
            title = "Без названия"
        }

        var db = LocalStorage.openDatabaseSync("NoteKeeper", "1.0", "Note Keeper Database", 1000000)
        var currentDate = new Date().toLocaleString()

        db.transaction(function(tx) {
            if (currentNoteId === null) {
                tx.executeSql(
                    'INSERT INTO notes(title, content, date) VALUES(?, ?, ?)',
                    [title, content, currentDate]
                )
            } else {
                tx.executeSql(
                    'UPDATE notes SET title = ?, content = ?, date = ? WHERE id = ?',
                    [title, content, currentDate, currentNoteId]
                )
            }
        })

        loadAllNotes()
        clearFields()
    }

    // Загрузка всех заметок
    function loadAllNotes() {
        var db = LocalStorage.openDatabaseSync("NoteKeeper", "1.0", "Note Keeper Database", 1000000)

        db.transaction(function(tx) {
            var result = tx.executeSql('SELECT * FROM notes ORDER BY id DESC')

            notesModel.clear()
            for(var i = 0; i < result.rows.length; i++) {
                var note = result.rows.item(i)
                notesModel.append({
                    "id": note.id,
                    "title": note.title,
                    "content": note.content,
                    "date": note.date
                })
            }
            updateFilteredNotes()
        })
    }

    // Удаление заметки
    function deleteNote(noteId) {
        var db = LocalStorage.openDatabaseSync("NoteKeeper", "1.0", "Note Keeper Database", 1000000)

        db.transaction(function(tx) {
            tx.executeSql('DELETE FROM notes WHERE id = ?', [noteId])
        })

        if (currentNoteId === noteId) {
            clearFields()
        }
        loadAllNotes()
    }

    // Очистка полей
    function clearFields() {
        titleField.text = ""
        contentField.text = ""
        currentNoteId = null
        saveButtonText.text = "➕ Создать заметку"
    }

    // Открытие заметки для редактирования
    function openNote(noteId, title, content) {
        currentNoteId = noteId
        titleField.text = title
        contentField.text = content
        saveButtonText.text = "✏️ Обновить заметку"
    }

    // Создание новой заметки
    function newNote() {
        clearFields()
        titleField.forceActiveFocus()
    }

    // Загрузка при старте
    Component.onCompleted: {
        initDatabase()
        loadAllNotes()
    }

    Text {
        id: text1
        font.pixelSize: 25 * (mainWindow.width/defwhith)
        text: qsTr("Note keeper")
        anchors.horizontalCenter: parent.horizontalCenter
    }

    // Левая панель со списком заметок
    Rectangle{
        id: rect1
        anchors.left: parent.left
        anchors.top: text1.bottom
        anchors.topMargin: 15
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        border.color: "black"
        border.width: 0.5
        radius: 10
        width: 315 * (mainWindow.width/defwhith)
        color: "#f5f5f5"

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 10

            // Кнопка новой заметки
            Button {
                width: parent.width
                height: 40
                background: Rectangle {
                    color: "#4CAF50"
                    radius: 5
                }
                contentItem: Text {
                    text: "➕ Новая заметка"
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    font.bold: true
                }
                onClicked: newNote()
            }

            // Поле поиска
            TextField {
                id: searchField
                width: parent.width
                placeholderText: "🔍 Поиск заметок..."
                onTextChanged: {
                    searchText = text
                    updateFilteredNotes()
                }
            }

            // Список заметок
            Text {
                text: "Мои заметки (" + filteredNotesModel.count + ")"
                font.bold: true
                font.pixelSize: 14
            }

            ListView {
                id: notesListView
                width: parent.width
                height: parent.height - 120
                clip: true
                model: filteredNotesModel

                delegate: Rectangle {
                    width: parent.width
                    height: 70
                    color: currentNoteId === model.id ? "#e3f2fd" : "white"
                    border.color: "#ddd"
                    border.width: 1
                    radius: 5

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            openNote(model.id, model.title, model.content)
                        }
                    }

                    Row {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 5

                        Column {
                            width: parent.width - 50

                            Text {
                                text: model.title
                                font.bold: true
                                font.pixelSize: 14
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            Text {
                                text: model.content.length > 50 ? model.content.substring(0, 50) + "..." : model.content
                                font.pixelSize: 11
                                color: "#666"
                                elide: Text.ElideRight
                                width: parent.width
                                height: 30
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                            }

                            Text {
                                text: model.date
                                font.pixelSize: 9
                                color: "#999"
                            }
                        }

                        Button {
                            text: "🗑"
                            width: 30
                            height: 30
                            background: Rectangle {
                                color: parent.pressed ? "#ffebee" : "transparent"
                                radius: 5
                            }
                            onClicked: {
                                deleteNote(model.id)
                            }
                        }
                    }
                }

                // Сообщение, если нет заметок
                Rectangle {
                    anchors.centerIn: parent
                    visible: notesListView.count === 0
                    color: "transparent"
                    Text {
                        text: "📝 Нет заметок\nНажмите '+' чтобы создать"
                        horizontalAlignment: Text.AlignHCenter
                        color: "#999"
                    }
                }
            }
        }
    }

    // Правая панель для редактирования
    Rectangle{
        id: rect2
        anchors.left: rect1.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.top: text1.bottom
        anchors.topMargin: 15
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        border.color: "black"
        border.width: 0.5
        radius: 10
        color: "white"

        Column {
            anchors.fill: parent
            anchors.margins: 15
            spacing: 15

            // Заголовок заметки
            TextField {
                id: titleField
                width: parent.width
                placeholderText: "Заголовок заметки..."
                font.bold: true
                font.pixelSize: 18
                background: Rectangle {
                    border.color: "#ddd"
                    border.width: 1
                    radius: 5
                }
                padding: 10
            }

            // Содержимое заметки
            TextArea {
                id: contentField
                width: parent.width
                placeholderText: "Текст заметки..."
                wrapMode: TextArea.Wrap
                height: parent.height - 120
                font.pixelSize: 14
                background: Rectangle {
                    border.color: "#ddd"
                    border.width: 1
                    radius: 5
                }
                padding: 10
            }

            // Кнопки действий
            Row {
                width: parent.width
                spacing: 10

                Button {
                    id: saveButton
                    width: parent.width / 2 - 5
                    height: 40
                    background: Rectangle {
                        color: "#2196F3"
                        radius: 5
                    }
                    contentItem: Text {
                        id: saveButtonText
                        text: "➕ Создать заметку"
                        color: "white"
                        horizontalAlignment: Text.AlignHCenter
                        font.bold: true
                    }
                    onClicked: {
                        saveNoteToDB(titleField.text, contentField.text)
                    }
                }

                Button {
                    width: parent.width / 2 - 5
                    height: 40
                    visible: currentNoteId !== null
                    background: Rectangle {
                        color: "#f44336"
                        radius: 5
                    }
                    contentItem: Text {
                        text: "🗑 Удалить"
                        color: "white"
                        horizontalAlignment: Text.AlignHCenter
                        font.bold: true
                    }
                    onClicked: {
                        if (currentNoteId !== null) {
                            deleteNote(currentNoteId)
                        }
                    }
                }
            }
        }
    }
}