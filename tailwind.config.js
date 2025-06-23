/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    extend: {
      fontFamily: {
        sans: ["Montserrat", "sans-serif"],
      },
      keyframes: {
        slideUp: {
          "0%": { transform: "translateY(100%)" },
          "100%": { transform: "translateY(0%)" },
        },
        shotUp: {
          "0%": { transform: "translateY(650%)" },
          "100%": { transform: "translateY(0%)" },
        },
        pop: {
          "0%": {
            transform: "scale(0.6)",
            opacity: "0.2",
            filter: "brightness(1.6)",
          },
          "50%": {
            transform: "scale(1.2)",
            opacity: "1",
            filter: "brightness(1.2)",
          },
          "100%": {
            transform: "scale(1)",
            opacity: "1",
            filter: "brightness(1)",
          },
        },
      },
      animation: {
        "slide-up": "slideUp 0.4s ease-out",
        "shot-up": "shotUp 0.3s ease-out",
        pop: "pop 300ms cubic-bezier(0.22, 1, 0.36, 1) forwards",
      },
    },
  },
  plugins: [],
};
