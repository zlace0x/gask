//
//  ContentView.swift
//  gask
//
//  Created by Zac Ler on 2/8/25.
//

import SwiftUI
import CoreData
import AppKit


func timeString(from timeInterval: TimeInterval) -> String {
        let minutes = Int(timeInterval) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

struct ContentView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Item.timestamp, ascending: true)],
        animation: .default)
    private var items: FetchedResults<Item>
    
    @State private var showingAddTask = false
    @State private var newTaskTitle = ""
    @State private var timers: [NSManagedObjectID: Timer] = [:]
    @State private var displayTimer: Timer?
    @State private var currentTime = Date()
    @State private var editingTaskID: NSManagedObjectID?
    @State private var showCompactMode = false
    @State private var activeTaskID: NSManagedObjectID?
    @State private var isHoveringWindow = false
    
    var activeTask: Item? {
        items.first { timers[$0.objectID] != nil }
    }
    
    private func saveContext() {
        do {
            try viewContext.save()
        } catch {
            let nsError = error as NSError
            print("Error saving context: \(nsError), \(nsError.userInfo)")
        }
    }
    
    private func restoreRunningTaskIfNeeded() {
        guard let runningTaskID = UserDefaults.standard.string(forKey: "runningTaskID") else { return }
        
        // Find the task with this ID
        for item in items {
            if item.objectID.uriRepresentation().absoluteString == runningTaskID {
                // Start timer for this task
                let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                    item.elapsedTime += 1
                    saveContext()
                }
                timers[item.objectID] = timer
                activeTaskID = item.objectID
                // Auto-switch to compact mode if timer was running
                showCompactMode = true
                break
            }
        }
    }
    
    var body: some View {
        ZStack {
            if showCompactMode, let task = activeTask {
                CompactModeView(
                    activeTask: task,
                    taskTitle: task.title ?? "Untitled",
                    elapsedTime: task.elapsedTime,
                    isRunning: timers[task.objectID] != nil,
                    currentTime: currentTime,
                    onToggleTimer: {
                        toggleTimer(for: task)
                    },
                    onClose: {
                        showCompactMode = false
                    }
                )
               
            } else {
                ZStack {
                    // Glass background
                    VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                        .opacity(isHoveringWindow ? 0.95 : 0.85)
                    
                    VStack(spacing: 0) {
                        // Task List
                        ScrollView {
                            VStack(spacing: 0) {
                                ForEach(items) { item in
                                    VStack(spacing: 0) {
                                        TaskRowView(
                                            item: item,
                                            isRunning: timers[item.objectID] != nil,
                                            isEditing: editingTaskID == item.objectID,
                                            currentTime: currentTime,
                                            onToggleComplete: { toggleComplete(for: item) },
                                            onToggleTimer: { toggleTimer(for: item) },
                                            onDelete: { deleteItem(item) },
                                            onEditTitle: { newTitle in
                                                item.title = newTitle
                                                saveContext()
                                                editingTaskID = nil
                                            },
                                            onStartEditing: {
                                                editingTaskID = item.objectID
                                            }
                                        )
                                        
                                        Divider()
                                            .background(Color.white.opacity(0.1))
                                            .padding(.leading, 16)
                                    }
                                }
                                
                                // Add task button at the end
                                Button(action: { showingAddTask = true }) {
                                    HStack {
                                        Image(systemName: "plus.circle")
                                            .font(.body)
                                        Text("Add Task")
                                            .font(.body)
                                    }
                                    .foregroundColor(.white.opacity(0.7))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                }
                                .buttonStyle(.plain)
                                .background(Color.white.opacity(0.05))
                            }
                        }
                        .background(Color.clear)
                        
                        // Bottom bar - removed compact mode toggle
                        HStack {
                            Spacer()
                        }
                        .frame(height: 8)
                        .background(Color.white.opacity(0.05))
                    }
                }
                .background(WindowAccessor { window in
                    // Enable window dragging for normal mode
                    window?.isMovableByWindowBackground = true
                })
                .frame(minHeight: 200, maxHeight: 600)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isHoveringWindow = hovering
                    }
                }
                .sheet(isPresented: $showingAddTask) {
                    AddTaskView(taskTitle: $newTaskTitle) {
                        addItem()
                        showingAddTask = false
                    }
                    .frame(width: 350, height: 200)
                }
                .onAppear {
                    // Ensure display timer is running
                    if displayTimer == nil {
                        displayTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
                            currentTime = Date()
                        }
                    }
                    
                    // Restore running task if any
                    restoreRunningTaskIfNeeded()
                }
                .onDisappear {
                    // Don't stop display timer here - let it run
                    
                    // Save running task ID
                    if let activeID = activeTaskID {
                        UserDefaults.standard.set(activeID.uriRepresentation().absoluteString, forKey: "runningTaskID")
                    } else {
                        UserDefaults.standard.removeObject(forKey: "runningTaskID")
                    }
                }
                .frame(width: 400)
            }
               
        }
    }
        
        private func toggleComplete(for item: Item) {
            withAnimation(.easeInOut(duration: 0.2)) {
                item.isCompleted.toggle()
                
                // Stop timer if running
                if item.isCompleted, let timer = timers[item.objectID] {
                    timer.invalidate()
                    timers.removeValue(forKey: item.objectID)
                }
                
                saveContext()
            }
        }
        
        private func toggleTimer(for item: Item) {
            // Don't allow timer for completed tasks
            if item.isCompleted {
                return
            }
            
            if let timer = timers[item.objectID] {
                // Stop timer
                timer.invalidate()
                timers.removeValue(forKey: item.objectID)
                activeTaskID = nil
                
                // Clear running task ID
                UserDefaults.standard.removeObject(forKey: "runningTaskID")
                
                // Exit compact mode when pausing
                showCompactMode = false
            } else {
                // Stop any other running timers first (only one active task at a time)
                for (id, timer) in timers {
                    timer.invalidate()
                    timers.removeValue(forKey: id)
                }
                
                // Start timer
                let timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                    item.elapsedTime += 1
                    saveContext()
                }
                timers[item.objectID] = timer
                activeTaskID = item.objectID
                
                // Save running task ID
                UserDefaults.standard.set(item.objectID.uriRepresentation().absoluteString, forKey: "runningTaskID")
                
                // Auto switch to compact mode when starting timer
                showCompactMode = true
            }
        }
        
        private func addItem() {
            withAnimation {
                let newItem = Item(context: viewContext)
                newItem.timestamp = Date()
                newItem.title = newTaskTitle.isEmpty ? "Untitled Task" : newTaskTitle
                newItem.isCompleted = false
                newItem.elapsedTime = 0
                
                saveContext()
                newTaskTitle = ""
            }
        }
        
        private func deleteItem(_ item: Item) {
            withAnimation {
                // Stop timer if running
                if let timer = timers[item.objectID] {
                    timer.invalidate()
                    timers.removeValue(forKey: item.objectID)
                }
                
                viewContext.delete(item)
                saveContext()
            }
        }
    
}
struct TaskRowView: View {
    let item: Item
    let isRunning: Bool
    let isEditing: Bool
    let currentTime: Date
    let onToggleComplete: () -> Void
    let onToggleTimer: () -> Void
    let onDelete: () -> Void
    let onEditTitle: (String) -> Void
    let onStartEditing: () -> Void
    
    @State private var isHovering = false
    @State private var editingTitle = ""
    @FocusState private var isFocused: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Checkbox
            Button(action: onToggleComplete) {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(item.isCompleted ? .white : .white.opacity(0.7))
            }
            .buttonStyle(.plain)
            
            // Task title
            if isEditing {
                TextField("Task name", text: $editingTitle)
                    .textFieldStyle(.plain)
                    .font(.body)
                    .focused($isFocused)
                    .onSubmit {
                        onEditTitle(editingTitle)
                    }
                    .onAppear {
                        editingTitle = item.title ?? "Untitled Task"
                        isFocused = true
                    }
            } else {
                Text(item.title ?? "Untitled Task")
                    .font(.body)
                    .foregroundColor(item.isCompleted ? .white.opacity(0.5) : .white)
                    .strikethrough(item.isCompleted)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if !item.isCompleted {
                            onStartEditing()
                        }
                    }
            }
            
            // Timer display
            Text(timeString(from: item.elapsedTime))
                .font(.system(.body, design: .monospaced))
                .foregroundColor(isRunning ? .white : .white.opacity(0.6))
                .frame(width: 50, alignment: .trailing)
            
            // Start/Stop button
            Button(action: onToggleTimer) {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .font(.caption)
                    .foregroundColor(isRunning ? .orange : .green)
            }
            .buttonStyle(.plain)
            .disabled(item.isCompleted)
            .opacity(item.isCompleted ? 0.5 : 1.0)
            
            // Delete button (visible on hover)
            Button(action: onDelete) {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .opacity(isHovering ? 1.0 : 0.0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(isHovering ? Color.white.opacity(0.1) : Color.clear)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovering = hovering
            }
        }
    }
}

struct CompactModeView: View {
    let activeTask: Item
    let taskTitle: String
    let elapsedTime: TimeInterval
    let isRunning: Bool
    let currentTime: Date
    let onToggleTimer: () -> Void
    let onClose: () -> Void
    
    @State private var windowWidth: CGFloat = 400
    @State private var isDragging = false
    @State private var initialDragWidth: CGFloat = 250
    
    var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .opacity(0.9)
            
            HStack(spacing: 12) {
                Text(taskTitle)
                    .font(.system(.body, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text(timeString(from: elapsedTime))
                    .font(.system(.body, design: .monospaced))
                    .foregroundColor(.white)
                    .frame(width: 50)
                
                Button(action: onToggleTimer) {
                    Image(systemName: isRunning ? "pause.fill" : "play.fill")
                        .font(.caption)
                        .foregroundColor(isRunning ? .orange : .green)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            
            // Resize handle on the right edge
            HStack {
                Spacer()
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: 10)
                    .overlay(
                        Rectangle()
                            .fill(Color.white.opacity(isDragging ? 0.3 : 0.1))
                            .frame(width: 4)
                    )
                    .contentShape(Rectangle())
                    .onHover { hovering in
                        if hovering {
                            NSCursor.resizeLeftRight.push()
                        } else {
                            NSCursor.pop()
                        }
                    }
                    .highPriorityGesture(
                        DragGesture()
                            .onChanged { value in
                                if !isDragging {
                                    isDragging = true
                                    initialDragWidth = windowWidth
                                }
                                windowWidth = max(200, min(600, initialDragWidth + value.translation.width))
                            }
                            .onEnded { _ in
                                isDragging = false
                            }
                    )
            }
        }
        .frame(width: windowWidth, height: 50)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}



struct AddTaskView: View {

    @Binding var taskTitle: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                .opacity(0.95)
            
            VStack(spacing: 20) {
                Text("New Task")
                    .font(.headline)
                    .foregroundColor(.white)
                
                TextField("Task title", text: $taskTitle)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        if !taskTitle.isEmpty {
                            onSave()
                        }
                    }
                
                HStack {
                    Button("Cancel") {
                        dismiss()
                    }
                    .keyboardShortcut(.escape)
                    
                    Spacer()
                    
                    Button("Add") {
                        onSave()
                    }
                    .keyboardShortcut(.return)
                    .disabled(taskTitle.isEmpty)
                }
            }
            .padding()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
// Helper extension for conditional view modifiers
extension View {
    @ViewBuilder func `if`<Content: View>(_ condition: Bool, transform: (Self) -> Content) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

private let taskFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .none
    formatter.timeStyle = .short
    return formatter
}()

struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode
    
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }
    
    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
        .frame(width: 400, height: 300)
}
