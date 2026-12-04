import { readFileSync } from "node:fs"
import { Model, Plugin, Provider } from "@opencode/plugin"

const PROVIDER_ID = "unsloth-studio"
const URL = "__UNSLOTH_URL__"
const API_KEY_FILE = "__UNSLOTH_API_KEY_FILE__"
const TIMEOUT = 4000
const REFRESH_MS = 60_000

function apiKey() {
  try {
    return readFileSync(API_KEY_FILE.replace(/^~(?=\/)/, process.env.HOME ?? "~"), "utf8").trim()
  } catch {
    return process.env.UNSLOTH_API_TOKEN ?? ""
  }
}

async function discover(key) {
  const headers = key ? { Authorization: `Bearer ${key}` } : {}
  const res = await fetch(`${URL}/models`, { signal: AbortSignal.timeout(TIMEOUT), headers })
  if (!res.ok) throw new Error(`HTTP ${res.status}`)
  const body = await res.json()
  const models = {}
  for (const model of body?.data ?? []) {
    const id = model?.id
    if (typeof id !== "string" || id.length === 0 || id === "__proto__" || id === "constructor") continue
    const name = model?.display_name || id
    const context = model?.context_length || model?.max_context_length
    models[id] = { name, ...(context ? { context } : {}) }
  }
  return models
}

function toModelInfos(models) {
  const branded = Provider.ID.make(PROVIDER_ID)
  return Object.entries(models).map(([id, entry]) => {
    const info = Model.Info.default(branded, Model.ID.make(id))
    info.name = entry.name
    if (entry.context) info.limit.context = entry.context
    return info
  })
}

export default Plugin.define({
  id: "unsloth.models",
  async setup(ctx) {
    const source = { models: [] }

    const load = async () => {
      const key = apiKey()
      try {
        source.models = toModelInfos(await discover(key))
      } catch {
        source.models = []
      }
      return key
    }

    await load()
    let signature = JSON.stringify(source.models.map((m) => [m.id, m.name]))

    await ctx.provider.transform((editor) => {
      if (source.models.length === 0) return
      editor.add({
        info: {
          ...Provider.Info.empty(Provider.ID.make(PROVIDER_ID)),
          name: "Unsloth Studio",
          activation: "enabled",
          package: "@opencode/ai/providers/openai-compatible",
          settings: { baseURL: URL, apiKey: apiKey() },
        },
        models: source.models,
      })
    })

    const timer = setInterval(async () => {
      await load()
      const nextSignature = JSON.stringify(source.models.map((m) => [m.id, m.name]))
      if (nextSignature === signature) return
      signature = nextSignature
      await ctx.provider.reload()
    }, REFRESH_MS)

    return () => clearInterval(timer)
  },
})
