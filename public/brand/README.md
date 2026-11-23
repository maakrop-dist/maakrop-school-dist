# MCP client brand assets

These SVG files are stored locally so OAuth consent and connection settings never load client-provided or remote image URLs at runtime.

Use the mark of the AI client or product that is actually connecting. Do not substitute a parent-company logo when the product has its own identity (for example, Gemini instead of Google, ERNIE instead of Baidu, and Mistral Vibe instead of the Mistral AI corporate mark).

Assets may come from theSVG, an official product repository/site, or a vetted open icon library when theSVG does not carry the correct product mark. All marks remain trademarks of their respective owners.

| Local asset      | Product represented | Source                                                                                                                  |
| ---------------- | ------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| `claude.svg`     | Claude              | theSVG `public/icons/claude/default.svg`                                                                                |
| `gemini.svg`     | Gemini              | theSVG `public/icons/gemini-google/default.svg`                                                                         |
| `grok.svg`       | Grok                | theSVG `public/icons/grok-xai/default.svg`                                                                              |
| `deepseek.svg`   | DeepSeek            | theSVG `public/icons/deepseek/color.svg`                                                                                |
| `qwen.svg`       | Qwen                | theSVG `public/icons/qwen/light.svg`                                                                                    |
| `kimi.svg`       | Kimi                | theSVG `public/icons/kimi/color.svg`                                                                                    |
| `zai.svg`        | Z.ai                | LobeHub Icons `packages/react-native/src/icons/ZAI/components/Mono.tsx`, verified against the current Z.ai product mark |
| `minimax.svg`    | MiniMax             | theSVG `public/icons/minimax/default.svg`                                                                               |
| `doubao.svg`     | Doubao              | theSVG `public/icons/doubao/color.svg`                                                                                  |
| `ernie.svg`      | ERNIE / Wenxin      | LobeHub Icons `packages/static-svg/icons/wenxin-color.svg`; intentionally not the Baidu corporate paw                   |
| `mistral.svg`    | Mistral Vibe        | official `mistralai/mistral-vibe` repository, `distribution/zed/icons/mistral_vibe.svg`                                 |
| `perplexity.svg` | Perplexity          | theSVG `public/icons/perplexity/color.svg`                                                                              |

An official product mark may be rendered only after the server-side client identity resolver has marked the connection as `recognized`. Declared names and arbitrary OAuth metadata continue to use the neutral MCP mark.
