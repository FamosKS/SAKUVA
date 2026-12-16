import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { afterEach, test } from "node:test";
import React from "react";
import { JSDOM } from "jsdom";

const dom = new JSDOM("<!doctype html><html><body></body></html>", {
  url: "http://localhost:3001/",
});
globalThis.IS_REACT_ACT_ENVIRONMENT = true;
globalThis.window = dom.window;
globalThis.self = dom.window;
globalThis.document = dom.window.document;
globalThis.HTMLElement = dom.window.HTMLElement;
globalThis.Element = dom.window.Element;
globalThis.Node = dom.window.Node;
globalThis.Event = dom.window.Event;
globalThis.MutationObserver = dom.window.MutationObserver;
Object.defineProperty(globalThis, "navigator", {
  value: dom.window.navigator,
  configurable: true,
});

const { act, cleanup, render } = await import("@testing-library/react");
const { HeroFinancialChart } = await import(
  "../components/landing/hero-financial-chart.tsx"
);
const { ScrollReveal } = await import(
  "../components/landing/scroll-reveal.tsx"
);

const frontendRoot = resolve(import.meta.dirname, "..");

afterEach(() => {
  cleanup();
  delete globalThis.IntersectionObserver;
  delete dom.window.matchMedia;
});

function mockMatchMedia(reduced) {
  dom.window.matchMedia = (query) => ({
    matches: query.includes("prefers-reduced-motion: reduce") ? reduced : false,
    media: query,
    onchange: null,
    addListener() { },
    removeListener() { },
    addEventListener() { },
    removeEventListener() { },
    dispatchEvent() {
      return false;
    },
  });
}

test("MOTION-01: HeroFinancialChart animates once on intersection and preserves actual vs forecast distinction", async () => {
  mockMatchMedia(false);
  let capturedCallback = null;
  let disconnectCount = 0;

  globalThis.IntersectionObserver = class {
    constructor(cb) {
      capturedCallback = cb;
    }
    observe() { }
    disconnect() {
      disconnectCount += 1;
    }
  };
  dom.window.requestAnimationFrame = (cb) => {
    cb(0);
    return 1;
  };
  dom.window.cancelAnimationFrame = () => { };

  const { container, getByTestId } = render(
    React.createElement(HeroFinancialChart),
  );

  const root = getByTestId("hero-financial-chart");
  assert.equal(root.getAttribute("data-reduced-motion"), "false");
  assert.equal(root.getAttribute("data-motion-state"), "armed");

  assert.ok(container.querySelector("path.sakuva-hero-actual-line"));
  assert.ok(container.querySelector("path.sakuva-hero-actual-area"));
  assert.ok(
    container.querySelector("clipPath#heroForecastClip rect.sakuva-hero-forecast-clip"),
  );
  assert.ok(container.querySelector("g.sakuva-hero-forecast-group path"));
  assert.equal(
    container
      .querySelector("g.sakuva-hero-forecast-group path")
      .getAttribute("stroke-dasharray"),
    "6 5",
  );
  assert.ok(container.querySelector("circle.sakuva-hero-marker-actual"));
  assert.ok(container.querySelector("circle.sakuva-hero-marker-forecast"));

  await act(async () => {
    capturedCallback([{ isIntersecting: true }]);
  });

  assert.equal(root.getAttribute("data-motion-state"), "visible");
  assert.ok(disconnectCount >= 1, "Observer must disconnect after one-shot reveal");
});

test("MOTION-02: HeroFinancialChart and ScrollReveal respect prefers-reduced-motion with immediate static rendering", () => {
  mockMatchMedia(true);
  let observeCount = 0;

  globalThis.IntersectionObserver = class {
    observe() {
      observeCount += 1;
    }
    disconnect() { }
  };

  Object.defineProperty(dom.window, "innerHeight", {
    value: 800,
    configurable: true,
  });

  const origRect = dom.window.HTMLElement.prototype.getBoundingClientRect;
  dom.window.HTMLElement.prototype.getBoundingClientRect = () => ({
    top: 1200,
    bottom: 1600,
    left: 0,
    right: 800,
    width: 800,
    height: 400,
    x: 0,
    y: 1200,
    toJSON() { },
  });

  try {
    const { container, getByTestId } = render(
      React.createElement(
        "div",
        null,
        React.createElement(HeroFinancialChart),
        React.createElement(
          ScrollReveal,
          { delayMs: 80 },
          React.createElement("p", null, "Konten SAKUVA"),
        ),
      ),
    );

    const hero = getByTestId("hero-financial-chart");
    assert.equal(hero.getAttribute("data-reduced-motion"), "true");
    assert.equal(hero.getAttribute("data-motion-state"), "reduced");

    const reveal = container.querySelector(".sakuva-reveal");
    assert.equal(reveal.getAttribute("data-reveal"), "static");
    assert.equal(
      observeCount,
      0,
      "Reduced motion must short-circuit without attaching IntersectionObserver",
    );
  } finally {
    dom.window.HTMLElement.prototype.getBoundingClientRect = origRect;
  }
});

test("MOTION-03: ScrollReveal reveals below-the-fold sections once on viewport entry", async () => {
  mockMatchMedia(false);
  let capturedCallback = null;
  let disconnectCount = 0;

  globalThis.IntersectionObserver = class {
    constructor(cb) {
      capturedCallback = cb;
    }
    observe() { }
    disconnect() {
      disconnectCount += 1;
    }
  };

  Object.defineProperty(dom.window, "innerHeight", {
    value: 800,
    configurable: true,
  });

  const origRect = dom.window.HTMLElement.prototype.getBoundingClientRect;
  dom.window.HTMLElement.prototype.getBoundingClientRect = () => ({
    top: 1200,
    bottom: 1600,
    left: 0,
    right: 800,
    width: 800,
    height: 400,
    x: 0,
    y: 1200,
    toJSON() { },
  });

  try {
    const { container } = render(
      React.createElement(
        ScrollReveal,
        null,
        React.createElement("section", null, "Fitur SAKUVA"),
      ),
    );
    const reveal = container.querySelector(".sakuva-reveal");
    assert.equal(reveal.getAttribute("data-reveal"), "hidden");

    await act(async () => {
      capturedCallback([{ isIntersecting: true }]);
    });

    assert.equal(reveal.getAttribute("data-reveal"), "visible");
    assert.ok(disconnectCount >= 1);
  } finally {
    dom.window.HTMLElement.prototype.getBoundingClientRect = origRect;
  }
});

test("MOTION-04: globals.css enforces reduced-motion overrides, pointer-gated hover lift, and custom easing without transition: all", () => {
  const css = readFileSync(resolve(frontendRoot, "app/globals.css"), "utf8");
  assert.match(css, /@media\s*\(prefers-reduced-motion:\s*reduce\)/);
  assert.match(css, /@media\s*\(hover:\s*hover\)\s*and\s*\(pointer:\s*fine\)/);
  assert.match(css, /--ease-ui:\s*cubic-bezier\(/);
  assert.match(css, /\.sakuva-hero-actual-line/);
  assert.match(css, /\.sakuva-hero-forecast-clip/);
  assert.match(css, /\.sakuva-reveal/);
  assert.equal(css.includes("transition: all"), false);
  assert.equal(css.includes("scale(0)"), false);
});

