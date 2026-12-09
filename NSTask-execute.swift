import Foundation

struct AppSignerTaskOutput {
    var output: String
    var status: Int32
    init(status: Int32, output: String) {
        self.status = status
        self.output = output
    }
}

extension Process {
    func launchSynchronousData(mergeStderr: Bool = true) -> (status: Int32, data: Data) {
        self.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        self.standardOutput = pipe
        if mergeStderr {
            self.standardError = pipe
        } else {
            self.standardError = FileHandle.nullDevice
        }
        let pipeFile = pipe.fileHandleForReading

        do {
            try self.run()
        } catch {
            pipeFile.closeFile()
            return (-1, Data(error.localizedDescription.utf8))
        }

        // Drain pipe completely to EOF before waiting for exit to avoid truncation or deadlock.
        let data = pipeFile.readDataToEndOfFile()
        pipeFile.closeFile()
        self.waitUntilExit()

        return (self.terminationStatus, data)
    }

    func launchSynchronous() -> AppSignerTaskOutput {
        let result = self.launchSynchronousData(mergeStderr: true)
        let output = String(data: result.data, encoding: .utf8)
            ?? String(data: result.data, encoding: .isoLatin1)
            ?? ""
        return AppSignerTaskOutput(status: result.status, output: output)
    }

    func execute(_ launchPath: String, workingDirectory: String?, arguments: [String]?, environment: [String: String]? = nil) -> AppSignerTaskOutput {
        self.executableURL = URL(fileURLWithPath: launchPath)
        if let arguments = arguments {
            self.arguments = arguments
        }
        if let workingDirectory = workingDirectory {
            self.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
        }
        if let environment = environment {
            var env = ProcessInfo.processInfo.environment
            for (key, value) in environment {
                env[key] = value
            }
            self.environment = env
        }
        return self.launchSynchronous()
    }

    func executeData(_ launchPath: String, workingDirectory: String?, arguments: [String]?, environment: [String: String]? = nil, mergeStderr: Bool = false) -> (status: Int32, data: Data) {
        self.executableURL = URL(fileURLWithPath: launchPath)
        if let arguments = arguments {
            self.arguments = arguments
        }
        if let workingDirectory = workingDirectory {
            self.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
        }
        if let environment = environment {
            var env = ProcessInfo.processInfo.environment
            for (key, value) in environment {
                env[key] = value
            }
            self.environment = env
        }
        return self.launchSynchronousData(mergeStderr: mergeStderr)
    }
}
