// Add your API Gateway endpoint after deploying the backend.
// Expected response: { "count": 123 }
const VISITOR_API_URL = ""; // Example: "https://abc123.execute-api.ap-south-1.amazonaws.com/prod/visitors"

document.getElementById("year").textContent = new Date().getFullYear();

const menuToggle = document.getElementById("menuToggle");
const mainNav = document.getElementById("mainNav");

menuToggle.addEventListener("click", () => {
  const isOpen = mainNav.classList.toggle("open");
  menuToggle.setAttribute("aria-expanded", String(isOpen));
  menuToggle.setAttribute("aria-label", isOpen ? "Close navigation" : "Open navigation");
  menuToggle.textContent = isOpen ? "×" : "☰";
});

mainNav.querySelectorAll("a").forEach(link => {
  link.addEventListener("click", () => {
    mainNav.classList.remove("open");
    menuToggle.setAttribute("aria-expanded", "false");
    menuToggle.textContent = "☰";
  });
});

async function loadVisitorCount() {
  const counter = document.getElementById("visitorCount");
  if (!VISITOR_API_URL) {
    counter.textContent = "—";
    counter.title = "Configure VISITOR_API_URL in script.js after deploying the API.";
    return;
  }

  try {
    const response = await fetch(VISITOR_API_URL, { method: "GET" });
    if (!response.ok) throw new Error(`API returned ${response.status}`);
    const data = await response.json();
    if (typeof data.count !== "number") throw new Error("API response must include a numeric count.");
    counter.textContent = data.count.toLocaleString();
  } catch (error) {
    console.error("Could not load visitor count:", error);
    counter.textContent = "—";
  }
}

loadVisitorCount();
