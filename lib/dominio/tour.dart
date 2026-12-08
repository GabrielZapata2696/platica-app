/// Ajuste que recuerda que el tour de bienvenida ya se vio.
const claveTourVisto = 'tour_visto';

/// El tour sale solo la primera vez (mientras el ajuste no valga '1').
bool debeMostrarTour(String? valor) => valor != '1';
