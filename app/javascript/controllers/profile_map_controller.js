import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "listToggle"]
  static values = {
    token: String,
    lists: Array,
    focusedList: Number
  }

  connect() {
    this.loadMapbox()
  }

  async loadMapbox() {
    if (typeof mapboxgl === "undefined") {
      setTimeout(() => this.loadMapbox(), 100)
      return
    }

    mapboxgl.accessToken = this.tokenValue

    this.map = new mapboxgl.Map({
      container: this.containerTarget,
      style: "mapbox://styles/mapbox/light-v11",
      center: [0, 20],
      zoom: 1.5,
      attributionControl: false
    })

    this.map.addControl(new mapboxgl.NavigationControl(), "top-right")

    // Add geolocation control for "locate me" functionality
    this.geolocateControl = new mapboxgl.GeolocateControl({
      positionOptions: {
        enableHighAccuracy: true
      },
      trackUserLocation: false,
      showUserHeading: false,
      showUserLocation: true
    })
    this.map.addControl(this.geolocateControl, "top-right")

    this.map.addControl(new mapboxgl.AttributionControl({ compact: true }), "bottom-right")

    this.map.on("load", async () => {
      await this.loadIcons()
      this.initializeLayers()
      this.fitBounds()
    })
  }

  // SVG icon definitions
  getSvgIcons() {
    return {
      star: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <path fill="${color}" stroke="#fff" stroke-width="1.5" d="M12 2l3.09 6.26L22 9.27l-5 4.87 1.18 6.88L12 17.77l-6.18 3.25L7 14.14 2 9.27l6.91-1.01L12 2z"/>
        </svg>
      `,
      flag: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <path fill="${color}" stroke="#fff" stroke-width="1.5" d="M4 21V4h16l-4 6 4 6H6v5z"/>
        </svg>
      `,
      heart: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <path fill="${color}" stroke="#fff" stroke-width="1.5" d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"/>
        </svg>
      `,
      bookmark: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <path fill="${color}" stroke="#fff" stroke-width="1.5" d="M17 3H7c-1.1 0-2 .9-2 2v16l7-3 7 3V5c0-1.1-.9-2-2-2z"/>
        </svg>
      `,
      pin: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <path fill="${color}" stroke="#fff" stroke-width="1.5" d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z"/>
        </svg>
      `,
      circle: (color) => `
        <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24">
          <circle cx="12" cy="12" r="8" fill="${color}" stroke="#fff" stroke-width="2"/>
        </svg>
      `
    }
  }

  async loadIcons() {
    const svgIcons = this.getSvgIcons()
    const iconsToLoad = []

    // Collect all unique icon+color combinations from list data
    this.listsValue.forEach((list) => {
      const icon = list.icon || "circle"
      const color = list.color || "#4285F4"
      const iconKey = `${icon}-${color.replace('#', '')}`

      if (!iconsToLoad.find(i => i.key === iconKey) && svgIcons[icon]) {
        iconsToLoad.push({
          key: iconKey,
          svg: svgIcons[icon](color)
        })
      }
    })

    // Load all icons
    for (const iconData of iconsToLoad) {
      await this.loadSvgImage(iconData.key, iconData.svg)
    }
  }

  loadSvgImage(name, svgString) {
    return new Promise((resolve) => {
      const img = new Image(24, 24)
      img.onload = () => {
        if (!this.map.hasImage(name)) {
          this.map.addImage(name, img, { sdf: false })
        }
        resolve()
      }
      img.onerror = () => resolve() // Continue even if image fails
      img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svgString.trim())
    })
  }

  initializeLayers() {
    const hasFocusedList = this.hasFocusedListValue && this.focusedListValue

    this.listsValue.forEach((list) => {
      const icon = list.icon || "circle"
      const color = list.color || "#4285F4"
      const iconKey = `${icon}-${color.replace('#', '')}`
      const sourceId = `list-${list.id}`
      const layerId = `list-layer-${list.id}`

      // Determine initial visibility based on focused list
      const isVisible = hasFocusedList ? (list.id === this.focusedListValue) : true

      // Create GeoJSON from places
      const geojson = {
        type: "FeatureCollection",
        features: list.places
          .filter(p => p.latitude && p.longitude)
          .map(place => ({
            type: "Feature",
            geometry: {
              type: "Point",
              coordinates: [parseFloat(place.longitude), parseFloat(place.latitude)]
            },
            properties: {
              title: place.title,
              address: place.address,
              listName: list.name,
              googleMapsLink: place.google_maps_link
            }
          }))
      }

      this.map.addSource(sourceId, { type: "geojson", data: geojson })

      // Use symbol layer with custom icon
      this.map.addLayer({
        id: layerId,
        type: "symbol",
        source: sourceId,
        layout: {
          "icon-image": iconKey,
          "icon-size": 1,
          "icon-allow-overlap": true,
          "icon-ignore-placement": true,
          "visibility": isVisible ? "visible" : "none"
        }
      })

      // Add hover popup
      const popup = new mapboxgl.Popup({
        closeButton: false,
        closeOnClick: false,
        offset: 15
      })

      this.map.on("mouseenter", layerId, (e) => {
        this.map.getCanvas().style.cursor = "pointer"
        const coords = e.features[0].geometry.coordinates.slice()
        const props = e.features[0].properties

        popup.setLngLat(coords)
          .setHTML(`
            <div class="font-medium">${props.title}</div>
            ${props.address ? `<div class="text-xs text-stone-500 mt-1">${props.address}</div>` : ''}
          `)
          .addTo(this.map)
      })

      this.map.on("mouseleave", layerId, () => {
        this.map.getCanvas().style.cursor = ""
        popup.remove()
      })

      // Open Google Maps on click
      this.map.on("click", layerId, (e) => {
        const props = e.features[0].properties
        if (props.googleMapsLink) {
          window.open(props.googleMapsLink, "_blank")
        }
      })
    })
  }

  fitBounds() {
    const bounds = new mapboxgl.LngLatBounds()
    let hasPoints = false
    const hasFocusedList = this.hasFocusedListValue && this.focusedListValue

    this.listsValue.forEach(list => {
      // If there's a focused list, only include its places in bounds
      if (hasFocusedList && list.id !== this.focusedListValue) {
        return
      }

      list.places.forEach(place => {
        if (place.latitude && place.longitude) {
          bounds.extend([parseFloat(place.longitude), parseFloat(place.latitude)])
          hasPoints = true
        }
      })
    })

    if (hasPoints) {
      this.map.fitBounds(bounds, { padding: 50, maxZoom: 12 })
    }
  }

  toggle(event) {
    const listId = event.currentTarget.dataset.listId
    const layerId = `list-layer-${listId}`
    const visibility = this.map.getLayoutProperty(layerId, "visibility")

    if (visibility === "none") {
      this.map.setLayoutProperty(layerId, "visibility", "visible")
      event.currentTarget.dataset.active = "true"
    } else {
      this.map.setLayoutProperty(layerId, "visibility", "none")
      event.currentTarget.dataset.active = "false"
    }
  }

  disconnect() {
    if (this.map) {
      this.map.remove()
    }
  }
}
