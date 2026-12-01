---
name: generate-showcase-from-video
description: >-
  Create a Flutter marketing site case study from a YouTube video.
  Use for flutter.dev/showcase stories in sites/www/content/showcase,
  including their Markdown, images, and company listing.
---

# Create a Flutter showcase story from a video

Use the interview or presentation transcript to write a case study for
`flutter.dev/showcase`.

## Workflow

### 1. Extract transcript

- Prompt the user for a YouTube URL if one hasn't been provided.
- From the repository root, run the marketing site's transcript tool.

  ```bash
  dart run sites/www/tool/get_video_transcript.dart "<youtube_url>"
  ```

### 2. Analyze & generate

- Analyze the transcript to identify:
  - **Customer/Company name**: Used for the final filename.
  - **Goal**: The problem they were solving (this content should be part of the introductory paragraphs without a header).
  - **Why Flutter**: Reasons for choosing Flutter. Must use a descriptive, story-specific section header in bold (e.g., `**Why Flutter? Accelerating Time-to-Market**`, `**Why Flutter? Unifying Fragmented Desktop Toolchains**`). Do NOT use generic `**Why Flutter?**`.
  - **Their solution**: Technical implementation details. Must use a descriptive, technical achievement section header in bold (e.g., `**Building with Flutter: Delightful UX meets AI**`, `**Building with Flutter: Real-Time Telemetry and Hardware Multiplexing**`). Do NOT use generic `**Their solution: Building with Flutter**`.
  - **Key metrics**: Quantifiable wins (Velocity, Reuse, FPS, Team size, etc. - mapped to the `**Key results and business impact**` header).
- **CRITICAL**: **DO NOT** use Markdown headers (e.g. `# Header`) in the content. Use **Bold Text** for the section titles as specified in [references/blog-format.md](references/blog-format.md).
- Use the detailed structure and tone guidelines in `references/blog-format.md`.

### 3. Generate image assets

- **MANDATORY**: Request an image (logo or app icon) from the user directly using the chat UI. The user can drag and drop or attach the image to the chat.
- **PROHIBITION**: **DO NOT** use browser tools, search engines, or external websites to find the logo yourself. You must always wait for the user to provide the official asset.
- **Image naming**: Image filenames (logo and card) MUST use underscores to separate words, even if the directory or slug uses hyphens (e.g., `global_citizen_logo.png`).
- Place the supplied image in
  `sites/www/content/showcase/images/third_party/case_studies/<customer_name>/`
  as both `<customer_name_underscored>_logo.png` and
  `<customer_name_underscored>_card.png`.

### 4. Output Markdown & update YAML

- Write the story directly to `sites/www/content/showcase/<customer_name>.md`.
  For example, the BMW story is `sites/www/content/showcase/bmw.md`.
- Use the YAML front matter from the
  [showcase format reference](references/blog-format.md).
  - **YAML safety**: Always quote values that contain colons.
  - **Headline**: The `headline` field MUST be exactly the `company_name` (e.g., `headline: "BMW"`). Do NOT add descriptions or slogans to the headline.
  - Specifically, `successMetrics` must include `perc` and `desc`.
  - Include the date field: `publishDate`.
- Include the `videoEmbedUrl` in the frontmatter if provided, formatting standard YouTube links as `/embed/` links (e.g., `https://www.youtube.com/embed/A3ApoV_QRio`).
- Set `logo` and `card` to paths relative to the story, starting with
  `images/third_party/case_studies/<customer_name>/`.
- Add the company to `sites/www/content/showcase/data/companies.yaml`
  if it doesn't already have an entry.
  If the company has a logo under `sites/www/content/images/third_party/logos/`,
  use its root-relative path starting with `/images/third_party/logos/`.
  Otherwise, prefix the story's `logo` value with `/showcase/`
  to reference the file saved in step 3.

## Best practices

- **Human-like tone**: Avoid robotic phrasing. The story should feel authentic and well-reasoned.
- **Metrics focus**: Always look for numbers. If the video mentions "shipped in 4 months," include it.
- **Safety**: Do not exaggerate claims beyond what is explicitly stated or strongly implied in the transcript.
- **Logos**: Never "guess" or search for a logo online. Brands are very specific about their visual identity; using an incorrect or low-quality logo from the web can damage the professional look of the showcase.
