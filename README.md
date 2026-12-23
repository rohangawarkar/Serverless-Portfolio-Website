# AWS Serverless Resume – Frontend

## Run locally
Open `index.html` in a browser, or run a local static server from this folder:

```bash
python -m http.server 8000
```

Then visit http://localhost:8000.

## Customize before publishing
1. Replace `Your Name`, initials `YN`, email address, LinkedIn and GitHub links.
2. Review experience dates, titles and bullets for accuracy.
3. Replace sample project links with your actual repositories.
4. Add your PDF resume at `assets/resume.pdf` (create the `assets` folder).
5. After deploying API Gateway + Lambda, paste the API endpoint into `VISITOR_API_URL` in `script.js`.

The visitor counter expects a JSON response shaped like:
```json
{ "count": 123 }
```

The counter intentionally displays a dash until an API endpoint is configured.
