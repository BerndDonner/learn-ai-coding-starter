import { spawn } from "node:child_process"
import { isAbsolute, resolve } from "node:path"

import { Plugin } from "@opencode/plugin"

interface SlopResult {
  stdout: string
  stderr: string
  exitCode: number
}

function runSloperator(file: string, cwd: string): Promise<SlopResult> {
  return new Promise((resolvePromise, reject) => {
    const child = spawn("uv", ["run", "--no-active", "sloperator.py", file], { cwd })

    let stdout = ""
    let stderr = ""

    child.stdout.setEncoding("utf8")
    child.stderr.setEncoding("utf8")
    child.stdout.on("data", (chunk) => {
      stdout += chunk
    })
    child.stderr.on("data", (chunk) => {
      stderr += chunk
    })

    child.on("error", reject)
    child.on("close", (code) => {
      resolvePromise({ stdout, stderr, exitCode: code ?? -1 })
    })
  })
}

export default Plugin.define({
  id: "run-slop",
  async setup(ctx) {
    const projectRoot = ctx.location.project.canonical

    await ctx.tool.transform((editor) => {
      editor.add({
        name: "run_slop",
        description:
          "Run a SlopLang program with Sloperator and return its stdout, stderr, and exit code as JSON.",
        input: {
          type: "object",
          properties: {
            path: {
              type: "string",
              description: "Path to the .slop file, relative to the project root or absolute.",
            },
          },
          required: ["path"],
          additionalProperties: false,
        },
        options: { codemode: false },
        execute: async (input) => {
          const { path } = input as { path: string }
          const file = isAbsolute(path) ? path : resolve(projectRoot, path)
          const result = await runSloperator(file, projectRoot)
          return { content: JSON.stringify(result) }
        },
      })
    })
  },
})
