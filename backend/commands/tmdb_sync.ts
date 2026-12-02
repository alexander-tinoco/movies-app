import { BaseCommand, flags } from '@adonisjs/core/ace'
import type { CommandOptions } from '@adonisjs/core/types/ace'

/** node ace tmdb:sync — actualiza cartelera, estrenos y funciones desde TMDB. */
export default class TmdbSync extends BaseCommand {
  static commandName = 'tmdb:sync'
  static description = 'Sincroniza películas, géneros y estrenos desde The Movie Database (TMDB)'
  static options: CommandOptions = { startApp: true }

  @flags.number({ description: 'Páginas de cada lista (20 películas por página)', default: 2 })
  declare pages: number

  @flags.boolean({ description: 'Avisar a los usuarios de los nuevos estrenos', default: true })
  declare notify: boolean

  async run() {
    const { default: TmdbSyncService } = await import('#services/tmdb_sync_service')
    const started = Date.now()
    try {
      const s = await TmdbSyncService.run({ pages: this.pages, notify: this.notify })
      this.logger.success(
        `TMDB: ${s.genres} géneros, ${s.nowShowing} en cartelera, ${s.upcoming} próximos ` +
          `(${s.created} nuevas, ${s.updated} actualizadas, ${s.archived} archivadas), ` +
          `${s.showtimesCreated} funciones nuevas en ${((Date.now() - started) / 1000).toFixed(1)} s`
      )
    } catch (error) {
      this.logger.error((error as Error).message)
      this.exitCode = 1
    }
  }
}
