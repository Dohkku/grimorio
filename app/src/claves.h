// Las claves de servicios que alguien da a Grimorio, en un archivo aparte que
// solo puede leer su dueño. No van con los demás ajustes a propósito: ese
// archivo se enseña, se copia y se pega en un informe de fallo sin pensarlo.
#pragma once
#include <QFile>
#include <QFileInfo>
#include <QSettings>

namespace claves {

inline QString archivo()
{
    return QFileInfo(QSettings(QSettings::IniFormat, QSettings::UserScope, QStringLiteral("Grimorio"),
                               QStringLiteral("claves")).fileName()).absoluteFilePath();
}

inline QString leer(const QString &cual)
{
    return QSettings(archivo(), QSettings::IniFormat).value(cual).toString();
}

inline void guardar(const QString &cual, const QString &valor)
{
    {
        QSettings s(archivo(), QSettings::IniFormat);
        if (valor.isEmpty()) s.remove(cual);
        else s.setValue(cual, valor);
    }
    QFile::setPermissions(archivo(), QFile::ReadOwner | QFile::WriteOwner);
}

} // namespace claves
