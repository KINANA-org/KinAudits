


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_packUses_SelectAll]

AS
BEGIN

SELECT        *
FROM            packUses

WHERE        (packUses.isActive = 1) 
END

GO

